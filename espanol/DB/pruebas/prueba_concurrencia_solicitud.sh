#!/usr/bin/env bash
# Prueba de concurrencia de la solicitud de cancelacion del doctor (SPEC-014 CA-04 y CA-09), dos escenarios por ronda: (A) dos sesiones aprueban
# la misma solicitud a la vez: exactamente una tiene exito, la otra recibe 51025 y queda un solo reembolso y una sola fila de bitacora del cambio a 5;
# (B) dos sesiones solicitan la cancelacion de la misma cita a la vez: exactamente una tiene exito, la otra recibe 51024 y queda una sola solicitud pendiente. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_solicitud.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta. La bitacora de estados es de solo insercion (RN-17):
# la prueba no desactiva disparadores ni restricciones ni borra filas; cada ronda usa un numero de corrida nuevo (prefijo PruebaSol). xd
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

# Segunda guarda por la conexion real, antes de cualquier escritura: el nombre que el servidor resuelve no debe estar protegido. xd
NOMBRE_REAL="$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb') THEN 'PROTEGIDA' ELSE 'OK' END" 2>&1 | head -1 | tr -d '\r')"
if [ "$NOMBRE_REAL" != "OK" ]; then
    echo "FALLA: la conexion resuelve una base protegida o no se pudo verificar ($NOMBRE_REAL)."; exit 2
fi

TMP="$(mktemp -d)" || { echo "FALLA: no se pudo crear el directorio temporal."; exit 2; }
# La limpieza borra dentro de TMP: nunca puede quedar vacio ni ser la raiz (revision de Codex de la PR 7) xd
case "$TMP" in /?*/?*) [ -d "$TMP" ] || { echo "FALLA: el directorio temporal no existe ($TMP)."; exit 2; } ;; *) echo "FALLA: directorio temporal invalido ($TMP)."; exit 2 ;; esac
alsalir() { case "$TMP" in /?*/?*) ;; *) return 0 ;; esac; rm -f "$TMP"/*; rmdir "$TMP" 2>/dev/null; }
trap alsalir EXIT
RONDAS=3
FALLAS=0

# Lanza dos sesiones con la misma preparacion ($1) y la misma llamada ($2) detras de una barrera comun: hora del servidor mas 5 s xd
# Una tercera sesion toma el candado agenda_citas en la barrera y lo suelta 1.5 s despues; las dos llamadas arrancan 0.3 s despues de la barrera
# y quedan esperando el mismo candado, asi que la ronda siempre prueba la carrera sin depender de que el sistema operativo las arranque a la vez. xd
# Deja las salidas en $TMP/a.out, $TMP/b.out y $TMP/h.out y los codigos en $TMP/a.rc, $TMP/b.rc y $TMP/h.rc xd
carrera_sql() {
    local trabajo="$1" llamada="$2" barrera
    barrera=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r')
    sesion() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
${trabajo}
IF CAST(GETDATE() AS time(3)) < CAST('${barrera}' AS time(3)) WAITFOR TIME '${barrera}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
${llamada}
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
    }
    retener() {
        sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${barrera}' AS time(3)) WAITFOR TIME '${barrera}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
DECLARE @rc int;
EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
IF @rc < 0 THROW 50002, N'No se obtuvo el candado de la agenda', 1;
PRINT 'H0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
WAITFOR DELAY '00:00:01.500';
PRINT 'H1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
COMMIT TRANSACTION;
SQL
    }
    ( retener > "$TMP/h.out" 2>&1; echo $? > "$TMP/h.rc" ) &
    ( sesion > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( sesion > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait
}

# Evalua una carrera: exactamente un exito, el otro con el error $1 y, ademas, que las dos sesiones esperaron juntas el candado de la agenda xd
# Devuelve 0 si todo coincide; si no, imprime el motivo y devuelve 1 xd
evaluar() {
    local err="$1" ronda="$2" etiqueta="$3"
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then
        echo "FALLA ronda $ronda ($etiqueta): una sesion llego tarde a la barrera"; return 1
    fi
    local RA RB OK_A=0 OK_B=0 E_A=0 E_B=0 A0 B0 H0 H1
    RA=$(cat "$TMP/a.rc"); RB=$(cat "$TMP/b.rc")
    marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }
    A0=$(marca "$TMP/a.out" T0); B0=$(marca "$TMP/b.out" T0); H0=$(marca "$TMP/h.out" H0); H1=$(marca "$TMP/h.out" H1)
    [ -n "$A0" ] && [ -n "$B0" ] || { echo "FALLA ronda $ronda ($etiqueta): faltan las marcas de tiempo de arranque"; return 1; }
    if [ "$(cat "$TMP/h.rc")" -ne 0 ] || [ -z "$H0" ] || [ -z "$H1" ]; then
        echo "FALLA ronda $ronda ($etiqueta): la sesion que retiene el candado fallo"; sed 's/^/  H: /' "$TMP/h.out"; return 1
    fi
    grep -q "^T1 " "$TMP/a.out" && [ "$RA" -eq 0 ] && OK_A=1
    grep -q "^T1 " "$TMP/b.out" && [ "$RB" -eq 0 ] && OK_B=1
    grep -q "Msg ${err}," "$TMP/a.out" && E_A=1
    grep -q "Msg ${err}," "$TMP/b.out" && E_B=1
    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda ($etiqueta): interbloqueo (1205)"; return 1
    elif [ $((OK_A + OK_B)) -ne 1 ]; then
        echo "FALLA ronda $ronda ($etiqueta): debia haber exactamente un exito (A=$OK_A B=$OK_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; return 1
    elif [ $((E_A + E_B)) -ne 1 ] || { [ "$OK_A" -eq 1 ] && [ "$E_A" -eq 1 ]; } || { [ "$OK_B" -eq 1 ] && [ "$E_B" -eq 1 ]; }; then
        echo "FALLA ronda $ronda ($etiqueta): la otra sesion debia recibir $err (A=$E_A B=$E_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; return 1
    elif ! awk -v h0="$H0" -v h1="$H1" -v a0="$A0" -v b0="$B0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        # Las dos sesiones deben arrancar con el candado ya tomado y antes de soltarlo; asi las dos esperaron el mismo candado xd
        echo "FALLA ronda $ronda ($etiqueta): las sesiones no esperaron juntas el candado (H0=$H0 A0=$A0 B0=$B0 H1=$H1), la ronda no probo concurrencia"; return 1
    fi
    return 0
}

for ronda in $(seq 1 "$RONDAS"); do
    RUN=$(( (RANDOM % 8900) + 1000 ))
    PREF="PruebaSol${RUN}"
    IDDOC="DOC-PRC-$(printf '%05d' $((RUN * 10 + 1)))"
    IDREC="REC-$(printf '%05d' $((RUN * 10 + 2)))"

    # Preparacion: doctor y recepcionista con cuenta, y dos pacientes con una cita pagada cada uno (dentro de 10 dias, el mismo doctor) xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @run int = ${RUN};
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PSC-' + CAST(@run AS varchar(4)) + '-%')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @room smallint, @doc int, @cta_doc int, @cta_rec int, @emp_rec int, @k int = 1;
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('Q' + CAST(@run AS varchar(4)) + '1', N'Consultorio concurrencia solicitudes');
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'doctor'), '${IDDOC}', 'x');
SET @cta_doc = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES (@cta_doc, 'PSC-' + CAST(@run AS varchar(4)) + '-1', N'Prueba', N'${PREF}D', 'PRUC' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @doc = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador) VALUES (@doc, 'PSC' + CAST(@run AS varchar(4)) + '1', @esp, @esp);
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), '${IDREC}', 'x');
SET @cta_rec = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES (@cta_rec, 'PSC-' + CAST(@run AS varchar(4)) + '-2', N'Prueba', N'${PREF}R', 'PRUC' + CAST(@run AS char(4)) + '02HABCDEA0', '2020-01-01');
WHILE @k <= 2
BEGIN
    DECLARE @pac int, @cita int, @lc int, @ev bigint;
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', N'${PREF}P' + CAST(@k AS nvarchar(2)), '1990-01-01');
    SET @pac = SCOPE_IDENTITY();
    DECLARE @ini datetime2(3) = DATEADD(minute, 30 * (@k - 1), DATEADD(hour, 16, CAST(CAST(DATEADD(day, 10, SYSUTCDATETIME()) AS date) AS datetime2(3))));
    DECLARE @creacion datetime2(3) = DATEADD(day, -1, SYSUTCDATETIME());
    DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp);
    INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                          fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @doc, @esp, @room,
            (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
            (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
            2, @ini, DATEADD(minute, 120, @ini), @precio, DATEADD(hour, 8, @creacion), @cta_doc, @creacion);
    SET @cita = SCOPE_IDENTITY();
    INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
    VALUES (@cita, '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19), @precio, @creacion, DATEADD(hour, 8, @creacion), 'paid');
    SET @lc = SCOPE_IDENTITY();
    INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
    VALUES (@lc, 'psc-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @creacion, @creacion);
    SET @ev = SCOPE_IDENTITY();
    INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
    VALUES (@lc, @ev, 'PSC-' + CAST(NEWID() AS varchar(36)), @precio, @creacion, @creacion);
    SET @k += 1;
END;
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi

    # Escenario A: la primera cita tiene una solicitud pendiente y dos sesiones la aprueban a la vez xd
    sql > "$TMP/sol.out" 2>&1 -Q "SET QUOTED_IDENTIFIER ON; DECLARE @f varchar(20) = (SELECT c.folio FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P1'); EXEC dbo.usp_solicitar_cancelacion_doctor @folio = @f, @motivo = N'Prueba de concurrencia', @identificador_doctor = '${IDDOC}';"
    if [ $? -ne 0 ]; then
        echo "FALLA ronda $ronda: la solicitud previa fallo"; sed 's/^/  /' "$TMP/sol.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    LLAMADA_A="DECLARE @s int = (SELECT s.id_solicitud_cancelacion FROM dbo.solicitud_cancelacion AS s JOIN dbo.cita AS c ON c.id_cita = s.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P1');"
    LLAMADA_A_EXEC="EXEC dbo.usp_resolver_solicitud_cancelacion @id_solicitud = @s, @decision = 'approve', @motivo = NULL, @identificador_recepcion = '${IDREC}';"
    carrera_sql "$LLAMADA_A" "$LLAMADA_A_EXEC"
    FALLO_A=0
    evaluar 51025 "$ronda" "aprobacion doble" || FALLO_A=1
    if [ "$FALLO_A" -eq 0 ]; then
        RES=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST((SELECT COUNT(*) FROM dbo.solicitud_reembolso r JOIN dbo.cita c ON c.id_cita = r.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P1' AND r.origen = 'doctor_cancellation') AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_estado_cita b JOIN dbo.cita c ON c.id_cita = b.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P1' AND b.id_estado_cita_nuevo = 5) AS varchar(5)) + ' ' + CAST((SELECT c.id_estado_cita FROM dbo.cita c JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P1') AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.solicitud_cancelacion s JOIN dbo.cita c ON c.id_cita = s.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P1' AND s.estado = 'approved') AS varchar(5))" | head -1 | tr -d '\r')
        if [ "$RES" != "1 1 5 1" ]; then
            echo "FALLA ronda $ronda (aprobacion doble): reembolsos, bitacora, estado y aprobadas = '$RES' (se esperaba 1 1 5 1)"; FALLO_A=1
        fi
    fi

    # Escenario B: la segunda cita no tiene solicitud y dos sesiones la solicitan a la vez xd
    LLAMADA_B="DECLARE @f varchar(20) = (SELECT c.folio FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P2');"
    LLAMADA_B_EXEC="EXEC dbo.usp_solicitar_cancelacion_doctor @folio = @f, @motivo = N'Prueba de concurrencia', @identificador_doctor = '${IDDOC}';"
    carrera_sql "$LLAMADA_B" "$LLAMADA_B_EXEC"
    FALLO_B=0
    evaluar 51024 "$ronda" "solicitud doble" || FALLO_B=1
    if [ "$FALLO_B" -eq 0 ]; then
        RES=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST((SELECT COUNT(*) FROM dbo.solicitud_cancelacion s JOIN dbo.cita c ON c.id_cita = s.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P2' AND s.estado = 'pending') AS varchar(5)) + ' ' + CAST((SELECT c.id_estado_cita FROM dbo.cita c JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P2') AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.solicitud_cancelacion s JOIN dbo.cita c ON c.id_cita = s.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P2') AS varchar(5))" | head -1 | tr -d '\r')
        if [ "$RES" != "1 2 1" ]; then
            echo "FALLA ronda $ronda (solicitud doble): pendientes, estado y total = '$RES' (se esperaba 1 2 1)"; FALLO_B=1
        fi
    fi

    if [ "$FALLO_A" -eq 0 ] && [ "$FALLO_B" -eq 0 ]; then
        echo "OK  ronda $ronda: aprobacion doble (un exito, un 51025, un reembolso, una fila de bitacora) y solicitud doble (un exito, un 51024, una pendiente)"
    else
        FALLAS=$((FALLAS + 1))
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas en $RONDAS rondas"
    exit 1
fi
echo "TOTAL $RONDAS rondas OK, 0 FALLA"
