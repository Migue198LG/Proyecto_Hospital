#!/usr/bin/env bash
# Prueba de concurrencia de la lectura de reembolsos (rubrica 3P, 038): una sesion retiene el candado 'agenda_citas' durante 7 s (como lo haria el barrido) y otra lee
# usp_listar_reembolsos_paciente con @retraso_minutos = 5. La lectura debe volver en menos de 1 s, sin esperar el candado. Cubre SOLO que el procedimiento no toma el applock; que la ruta no llame ni espere el barrido lo prueba app/server/test/refundsRead.test.ts. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_reembolsos.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. No escribe ninguna fila de negocio. xd
set -u

DB="${1:-}"
if [ -z "$DB" ]; then
    echo "FALLA: falta el nombre de la base de prueba (primer argumento)"; exit 2
fi
# Comparacion sin distinguir mayusculas: en un servidor insensible a mayusculas hospital es Hospital. xd
DB_MIN="$(printf '%s' "$DB" | tr '[:upper:]' '[:lower:]')"
case "$DB_MIN" in
    hospital|hospital_tarea4|hosprevlleg|master|model|msdb|tempdb)
        echo "FALLA: $DB no es una base de prueba permitida"; exit 2 ;;
esac
case "$DB" in
    *[!A-Za-z0-9_]*) echo "FALLA: el nombre de la base solo admite letras, digitos y guion bajo"; exit 2 ;;
esac

ENV_FILE="${HOME}/.hospital-dev/mssql.env"
[ -f "$ENV_FILE" ] || { echo "FALLA: no existe $ENV_FILE"; exit 2; }
set -a; . "$ENV_FILE"; set +a

# Ejecuta SQL por la entrada estandar en el contenedor de desarrollo, sobre la base de prueba xd
sql() {
    docker exec -i hospital-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -I -d "$DB" "$@"
}

# Segunda guarda por la conexion real, antes de cualquier lectura: el nombre que el servidor resuelve no debe estar protegido. xd
NOMBRE_REAL="$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb') THEN 'PROTEGIDA' ELSE 'OK' END" 2>&1 | head -1 | tr -d '[:space:]')"
if [ "$NOMBRE_REAL" != "OK" ]; then
    echo "FALLA: la conexion resuelve una base protegida o no se pudo verificar ($NOMBRE_REAL)."; exit 2
fi

TMP="$(mktemp -d)" || { echo "FALLA: no se pudo crear el directorio temporal."; exit 2; }
case "$TMP" in /?*/?*) [ -d "$TMP" ] || { echo "FALLA: el directorio temporal no existe ($TMP)."; exit 2; } ;; *) echo "FALLA: directorio temporal invalido ($TMP)."; exit 2 ;; esac
alsalir() { case "$TMP" in /?*/?*) ;; *) return 0 ;; esac; rm -f "$TMP"/*; rmdir "$TMP" 2>/dev/null; }
trap alsalir EXIT

FALLAS=0
fallo() { echo "FALLA: $1"; FALLAS=$((FALLAS + 1)); }

# Un paciente con cuenta y con al menos un reembolso en la semilla xd
sql -h -1 -W -Q "SET NOCOUNT ON; SELECT TOP (1) CONCAT(p.id_cuenta_usuario, ' ', p.id_paciente) FROM dbo.paciente AS p WHERE p.id_cuenta_usuario IS NOT NULL
    AND EXISTS (SELECT 1 FROM dbo.cita AS c JOIN dbo.solicitud_reembolso AS r ON r.id_cita = c.id_cita WHERE c.id_paciente = p.id_paciente) ORDER BY p.id_paciente" > "$TMP/datos.out" 2>&1
CTA="$(head -1 "$TMP/datos.out" | awk '{print $1}')"; PAC="$(head -1 "$TMP/datos.out" | awk '{print $2}')"
case "$CTA$PAC" in ''|*[!0-9]*) echo "FALLA: no hay paciente con cuenta y reembolsos en la semilla ($(head -1 "$TMP/datos.out"))"; exit 2 ;; esac

# Sesion A: retiene el candado 7 s dentro de una transaccion (el barrido lo toma igual) xd
sql > "$TMP/a.out" 2>&1 <<SQL &
SET NOCOUNT ON;
DECLARE @rc int;
BEGIN TRANSACTION;
EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 5000;
PRINT CONCAT('A candado rc=', @rc);
WAITFOR DELAY '00:00:07';
COMMIT TRANSACTION;
SQL
PID_A=$!
sleep 2

# Sesion B: primero comprueba que el candado esta retenido (sin esperar) y despues lee los reembolsos con el retraso xd
sql -h -1 -W > "$TMP/b.out" 2>&1 <<SQL
SET NOCOUNT ON;
DECLARE @rc int, @t0 datetime2(3), @t1 datetime2(3), @n int;
BEGIN TRANSACTION;
EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 0;
COMMIT TRANSACTION;
CREATE TABLE #r (refundId int, folio varchar(20), specialty nvarchar(100), doctor nvarchar(200), paidAmount decimal(12,2), [percent] decimal(5,2), amount decimal(12,2),
                 origin varchar(28), state varchar(10), requestedAt datetime2(3), executedAt datetime2(3));
SET @t0 = SYSUTCDATETIME();
INSERT INTO #r EXEC dbo.usp_listar_reembolsos_paciente @id_cuenta_actor = ${CTA}, @id_paciente = ${PAC}, @retraso_minutos = 5;
SET @t1 = SYSUTCDATETIME();
SELECT @n = COUNT(*) FROM #r;
SELECT CONCAT('RESULTADO candado_rc=', @rc, ' filas=', @n, ' ms=', DATEDIFF(millisecond, @t0, @t1));
SQL
wait "$PID_A"

LINEA="$(grep '^RESULTADO' "$TMP/b.out" | head -1)"
if [ -z "$LINEA" ]; then fallo "la sesion B no devolvio resultado: $(head -3 "$TMP/b.out" | tr '\n' ' ')"; fi
RC="$(printf '%s' "$LINEA" | sed -n 's/.*candado_rc=\(-\{0,1\}[0-9]*\).*/\1/p')"
FILAS="$(printf '%s' "$LINEA" | sed -n 's/.*filas=\([0-9]*\).*/\1/p')"
MS="$(printf '%s' "$LINEA" | sed -n 's/.*ms=\([0-9]*\).*/\1/p')"
grep -q 'A candado rc=[01]' "$TMP/a.out" || fallo "la sesion A no obtuvo el candado: $(head -3 "$TMP/a.out" | tr '\n' ' ')"
[ "$RC" = "-1" ] || fallo "el candado no estaba retenido durante la lectura (rc=$RC)"
[ -n "$FILAS" ] && [ "$FILAS" -ge 1 ] || fallo "la lectura no devolvio filas ($FILAS)"
[ -n "$MS" ] && [ "$MS" -lt 1000 ] || fallo "la lectura tardo ${MS:-?} ms con el candado retenido (debe ser menos de 1000)"

if [ "$FALLAS" -gt 0 ]; then echo "TOTAL $FALLAS FALLA"; exit 1; fi
echo "OK  la lectura de reembolsos volvio en ${MS} ms con el candado agenda_citas retenido (${FILAS} filas)"
echo "TOTAL 1 caso OK, 0 FALLA"
