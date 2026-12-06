#!/usr/bin/env bash
# Prueba de concurrencia de las anulaciones de venta (SPEC-016 CA-03 y CA-08), dos escenarios por ronda: (A) dos sesiones del cajero solicitan la anulacion de
# la misma venta a la vez: exactamente una tiene exito, la otra recibe 51232 y queda una sola solicitud pendiente; (B) dos sesiones del administrador deciden
# la misma solicitud a la vez: exactamente una tiene exito, la otra recibe 51235 y queda una sola decision guardada. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_administracion.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Solo en una copia de prueba; deja sus ventas y solicitudes en esa copia (las solicitudes son de solo insercion, RN-17); no desactiva disparadores ni
# restricciones ni borra filas; cada ronda crea sus propias ventas. xd
set -u

DB="${1:-}"
if [ -z "$DB" ]; then
    echo "FALLA: falta el nombre de la base de prueba (primer argumento)"; exit 2
fi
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

sql() {
    docker exec -i hospital-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -I -d "$DB" "$@"
}

NOMBRE_REAL="$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb') THEN 'PROTEGIDA' ELSE 'OK' END" 2>&1 | head -1 | tr -d '\r')"
if [ "$NOMBRE_REAL" != "OK" ]; then
    echo "FALLA: la conexion resuelve una base protegida o no se pudo verificar ($NOMBRE_REAL)."; exit 2
fi

TMP="$(mktemp -d)" || { echo "FALLA: no se pudo crear el directorio temporal."; exit 2; }
case "$TMP" in /?*/?*) [ -d "$TMP" ] || { echo "FALLA: el directorio temporal no existe ($TMP)."; exit 2; } ;; *) echo "FALLA: directorio temporal invalido ($TMP)."; exit 2 ;; esac
alsalir() { case "$TMP" in /?*/?*) ;; *) return 0 ;; esac; rm -f "$TMP"/*; rmdir "$TMP" 2>/dev/null; }
trap alsalir EXIT
RONDAS=5
FALLAS=0

# Lanza dos sesiones con la misma llamada ($1) detras de una barrera comun (hora del servidor mas 4 s) xd
carrera_sql() {
    local llamada="$1" barrera
    barrera=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 4, GETDATE()), 114)" | head -1 | tr -d '\r')
    sesion() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${barrera}' AS time(3)) WAITFOR TIME '${barrera}';
ELSE PRINT 'BARRERA PERDIDA';
${llamada}
PRINT 'FIN';
SQL
    }
    ( sesion > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( sesion > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait
}

# Exactamente un exito y la otra sesion con el error $1 xd
evaluar() {
    local err="$1" ronda="$2" etiqueta="$3" OK_A=0 OK_B=0 E_A=0 E_B=0
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda ($etiqueta): una sesion llego tarde a la barrera"; return 1
    fi
    grep -q "^FIN" "$TMP/a.out" && [ "$(cat "$TMP/a.rc")" -eq 0 ] && OK_A=1
    grep -q "^FIN" "$TMP/b.out" && [ "$(cat "$TMP/b.rc")" -eq 0 ] && OK_B=1
    grep -q "Msg ${err}," "$TMP/a.out" && E_A=1
    grep -q "Msg ${err}," "$TMP/b.out" && E_B=1
    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda ($etiqueta): interbloqueo (1205)"; return 1
    elif [ $((OK_A + OK_B)) -ne 1 ]; then
        echo "FALLA ronda $ronda ($etiqueta): debia haber exactamente un exito (A=$OK_A B=$OK_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; return 1
    elif [ $((E_A + E_B)) -ne 1 ] || { [ "$OK_A" -eq 1 ] && [ "$E_A" -eq 1 ]; } || { [ "$OK_B" -eq 1 ] && [ "$E_B" -eq 1 ]; }; then
        echo "FALLA ronda $ronda ($etiqueta): la otra sesion debia recibir $err (A=$E_A B=$E_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; return 1
    fi
    return 0
}

for ronda in $(seq 1 "$RONDAS"); do
    RUN=$(( (RANDOM % 8900) + 1000 ))
    FOLIO="VTA-2097-$(printf '%06d' $((RUN * 10 + ronda)))"
    # Preparacion: una venta finalizada del cajero CAJ-00001 xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
DECLARE @cta int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'CAJ-00001');
INSERT INTO dbo.venta (folio_recibo, id_cuenta_cajero, nombre_cliente, estado, monto_total, fecha_finalizacion) VALUES ('${FOLIO}', @cta, N'Cliente de concurrencia', 'finalized', 10.00, SYSUTCDATETIME());
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi

    # A: dos solicitudes simultaneas de la misma venta xd
    carrera_sql "EXEC dbo.usp_solicitar_anulacion_venta @identificador_cajero = 'CAJ-00001', @folio_venta = '${FOLIO}', @motivo = N'Concurrencia';"
    evaluar 51232 "$ronda" "solicitudes simultaneas" || FALLAS=$((FALLAS + 1))
    N=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta s JOIN dbo.venta v ON v.id_venta = s.id_venta WHERE v.folio_recibo = '${FOLIO}' AND s.estado = 'pending'" | head -1 | tr -d '\r ')
    if [ "$N" != "1" ]; then echo "FALLA ronda $ronda (solicitudes simultaneas): quedaron $N solicitudes pendientes, debia quedar una"; FALLAS=$((FALLAS + 1)); fi

    # B: dos decisiones simultaneas de esa solicitud xd
    ANU=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT dbo.fn_folio_anulacion(s.id_solicitud_anulacion_venta, s.fecha_solicitud) FROM dbo.solicitud_anulacion_venta s JOIN dbo.venta v ON v.id_venta = s.id_venta WHERE v.folio_recibo = '${FOLIO}' AND s.estado = 'pending'" | head -1 | tr -d '\r ')
    carrera_sql "EXEC dbo.usp_decidir_anulacion_venta @identificador_administrador = 'ADM-00001', @folio_anulacion = '${ANU}', @decision = 'approved', @motivo = N'Concurrencia';"
    evaluar 51235 "$ronda" "decisiones simultaneas" || FALLAS=$((FALLAS + 1))
    N=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.solicitud_anulacion_venta s JOIN dbo.venta v ON v.id_venta = s.id_venta WHERE v.folio_recibo = '${FOLIO}' AND s.estado = 'approved'" | head -1 | tr -d '\r ')
    if [ "$N" != "1" ]; then echo "FALLA ronda $ronda (decisiones simultaneas): quedaron $N decisiones, debia quedar una"; FALLAS=$((FALLAS + 1)); fi
done

if [ "$FALLAS" -eq 0 ]; then
    echo "OK: $RONDAS rondas, 2 escenarios, 0 FALLA"
    exit 0
fi
echo "FALLA: $FALLAS problemas en $RONDAS rondas"
exit 1
