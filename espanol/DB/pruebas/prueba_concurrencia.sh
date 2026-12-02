#!/usr/bin/env bash
# Prueba de concurrencia de la agenda: dos reservas simultaneas con candados cruzados no deben dar interbloqueo (1205). xd
# Doctor D1 con paciente P1 y doctor D2 con paciente P2 tienen retenciones vencidas; luego P2 reserva con D1 y P1 con D2 al mismo tiempo. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia.sh <copia de prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# Solo en una copia de prueba: deja filas de prueba; nunca en la base que se presenta. xd
set -u

DB="${1:-}"
# Comparacion sin distinguir mayusculas: en un servidor insensible a mayusculas hospital es Hospital. xd
DB_MIN="$(printf '%s' "$DB" | tr '[:upper:]' '[:lower:]')"
case "$DB_MIN" in
    ""|hospital|hospital_tarea4|hosprevlleg|master|model|msdb|tempdb)
        echo "FALLA: indique una copia de prueba como primer argumento (nunca Hospital)."; exit 2 ;;
esac

ENV_FILE="${HOME}/.hospital-dev/mssql.env"
[ -f "$ENV_FILE" ] || { echo "FALLA: no existe $ENV_FILE"; exit 2; }
set -a; . "$ENV_FILE"; set +a

# Ejecuta SQL por la entrada estandar en el contenedor de desarrollo xd
sql() {
    docker exec -i hospital-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -I -d "$DB" "$@"
}

# Segunda guarda por la conexion real, antes de cualquier escritura: el nombre que el servidor resuelve no debe estar protegido. xd
NOMBRE_REAL="$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb') THEN 'PROTEGIDA' ELSE 'OK' END" 2>&1 | head -1 | tr -d '\r')"
if [ "$NOMBRE_REAL" != "OK" ]; then
    echo "FALLA: la conexion resuelve una base protegida o no se pudo verificar ($NOMBRE_REAL)."; exit 2
fi

TMP="$(mktemp -d)" || { echo "FALLA: no se pudo crear el directorio temporal."; exit 2; }
# La limpieza borra dentro de TMP: nunca puede quedar vacio ni ser la raiz (revision de Codex de la PR 7) xd
case "$TMP" in /?*/?*) [ -d "$TMP" ] || { echo "FALLA: el directorio temporal no existe ($TMP)."; exit 2; } ;; *) echo "FALLA: directorio temporal invalido ($TMP)."; exit 2 ;; esac
trap 'case "$TMP" in /?*/?*) rm -f "$TMP"/*; rmdir "$TMP" 2>/dev/null ;; esac' EXIT
RONDAS=3
FALLAS=0

for ronda in $(seq 1 "$RONDAS"); do
    # Numero de corrida de 4 digitos que no choque con corridas anteriores xd
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaConc${RUN}"

    # Preparacion: recepcion, doctores, pacientes y las dos retenciones vencidas (referencia de hace 10 dias) xd
    sql > "$TMP/setup.out" 2>&1 <<EOF
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @run int = ${RUN};
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRC-' + CAST(@run AS varchar(4)) + '-%')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @rec int, @cons1 smallint, @cons2 smallint, @d1 int, @d2 int, @p1 int, @p2 int, @c1 int, @c2 int;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena)
VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), 'recc' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @rec = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('C' + CAST(@run AS varchar(4)) + '1', N'Consultorio concurrencia 1');
SET @cons1 = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('C' + CAST(@run AS varchar(4)) + '2', N'Consultorio concurrencia 2');
SET @cons2 = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRC-' + CAST(@run AS varchar(4)) + '-1', N'Prueba', N'${PREF}D1', 'PRUC' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @d1 = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRC-' + CAST(@run AS varchar(4)) + '-2', N'Prueba', N'${PREF}D2', 'PRUC' + CAST(@run AS char(4)) + '02HABCDEA0', '2020-01-01');
SET @d2 = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador)
VALUES (@d1, 'PRC' + CAST(@run AS varchar(4)) + '1', @esp, @esp), (@d2, 'PRC' + CAST(@run AS varchar(4)) + '2', @esp, @esp);
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, id_cuenta_creacion)
SELECT x.id, t.id_turno, d.n, t.hora_inicio, t.hora_fin, x.cons, '2026-01-01', @rec
FROM (VALUES (@d1, @cons1), (@d2, @cons2)) AS x(id, cons)
CROSS JOIN (VALUES (1), (2), (3), (4), (5), (6), (7)) AS d(n)
CROSS JOIN dbo.turno AS t
WHERE t.codigo IN ('morning', 'afternoon');
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'pc1' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @c1 = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'pc2' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @c2 = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@c1, N'Prueba', N'${PREF}P1', '1990-01-01', 'PRUQ' + CAST(@run AS char(4)) + '01HABCDEA0');
SET @p1 = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@c2, N'Prueba', N'${PREF}P2', '1991-01-01', 'PRUQ' + CAST(@run AS char(4)) + '02HABCDEA0');
SET @p2 = SCOPE_IDENTITY();

-- Retenciones vencidas: referencia de hace 10 dias, inicio 5 dias despues a las 10:00 locales (miercoles o no, hay bloques todos los dias) xd
DECLARE @ref datetime2(3) = DATEADD(day, -10, CAST(CAST(SYSUTCDATETIME() AS datetime2(0)) AS datetime2(3)));
DECLARE @ini datetime2(3) = dbo.fn_utc_desde_local(DATEADD(hour, 10, CAST(DATEADD(day, 5, CAST(dbo.fn_hora_local(@ref) AS date)) AS datetime2(3))));
EXEC dbo.usp_agendar_cita_con_referencia @p1, @d1, @esp, @ini, @ref, NULL;
EXEC dbo.usp_agendar_cita_con_referencia @p2, @d2, @esp, @ini, @ref, NULL;
EOF
    if [ $? -ne 0 ]; then
        echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi

    # Sesion A: P2 con D1; sesion B: P1 con D2; ambas para dentro de 5 dias a las 10:00 locales xd
    # Barrera comun: hora del servidor mas 5 s, calculada una vez, para que ambas sesiones arranquen juntas xd
    BARRERA=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r')
    reservar() {
        local pac="$1" doc="$2"
        sql <<EOF
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @p int = (SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}${pac}');
DECLARE @d int = (SELECT e.id_empleado FROM dbo.empleado AS e WHERE e.apellido_paterno = N'${PREF}${doc}');
DECLARE @ini datetime2(3) = dbo.fn_utc_desde_local(DATEADD(hour, 10, CAST(DATEADD(day, 5, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)) AS datetime2(3))));
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_agendar_cita_con_referencia @p, @d, @esp, @ini, NULL, NULL;
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EOF
    }
    ( reservar P2 D1 > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( reservar P1 D2 > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait

    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    RA=$(cat "$TMP/a.rc"); RB=$(cat "$TMP/b.rc")
    # Segundos del dia de la marca T0 o T1 de un archivo de salida xd
    marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }
    A0=$(marca "$TMP/a.out" T0); A1=$(marca "$TMP/a.out" T1); B0=$(marca "$TMP/b.out" T0); B1=$(marca "$TMP/b.out" T1)
    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda: interbloqueo (1205)"; FALLAS=$((FALLAS + 1))
    elif [ "$RA" -ne 0 ] || [ "$RB" -ne 0 ]; then
        echo "FALLA ronda $ronda: una reserva fallo (A=$RA B=$RB)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif ! grep -q "CIT-" "$TMP/a.out" || ! grep -q "CIT-" "$TMP/b.out"; then
        echo "FALLA ronda $ronda: una reserva no devolvio folio"; FALLAS=$((FALLAS + 1))
    elif [ -z "$A0" ] || [ -z "$A1" ] || [ -z "$B0" ] || [ -z "$B1" ]; then
        echo "FALLA ronda $ronda: faltan las marcas de tiempo de las sesiones"; FALLAS=$((FALLAS + 1))
    elif ! awk -v a0="$A0" -v a1="$A1" -v b0="$B0" -v b1="$B1" 'BEGIN { exit !(a0 < b1 && b0 < a1) }'; then
        echo "FALLA ronda $ronda: las sesiones no se traslaparon (A $A0-$A1, B $B0-$B1), la ronda no probo concurrencia"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  ronda $ronda: las dos reservas cruzadas se traslaparon y terminaron sin interbloqueo"
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS de $RONDAS rondas fallaron"
    exit 1
fi
echo "TOTAL $RONDAS rondas OK, 0 FALLA"
