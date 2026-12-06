#!/usr/bin/env bash
# Prueba de concurrencia de la consulta en curso (018_consultas.sql, M5; D-30, RN-45), tres escenarios por ronda: (A) dos autoguardados con la misma
# revision a la vez: exactamente uno tiene exito, el otro recibe 51142, y la receta guarda el contenido del que gano; (B) un guardado y un cierre con la
# misma revision a la vez: exactamente uno tiene exito (si gana el cierre, el guardado recibe 51143; si gana el guardado, el cierre recibe 51142) y nunca
# queda una receta emitida con otro contenido; (C) dos cierres a la vez: exactamente uno tiene exito, el otro recibe 51143, y queda un solo folio y una sola
# fila de historial completed. En cada escenario se comprueba que las dos sesiones esperaron juntas el candado de la agenda y quien lo retuvo. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_consulta.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta. Las bitacoras son de solo insercion: la prueba no
# desactiva disparadores ni restricciones ni borra filas; cada ronda usa un numero de corrida nuevo (prefijo PruebaCons). xd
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
# La limpieza borra dentro de TMP: nunca puede quedar vacio ni ser la raiz xd
case "$TMP" in /?*/?*) [ -d "$TMP" ] || { echo "FALLA: el directorio temporal no existe ($TMP)."; exit 2; } ;; *) echo "FALLA: directorio temporal invalido ($TMP)."; exit 2 ;; esac
alsalir() { case "$TMP" in /?*/?*) ;; *) return 0 ;; esac; rm -f "$TMP"/*; rmdir "$TMP" 2>/dev/null; }
trap alsalir EXIT
RONDAS=3
FALLAS=0

# Lanza dos sesiones con la misma preparacion ($1) y la misma llamada ($2) detras de una barrera comun: hora del servidor mas 5 s xd
# Una tercera sesion toma el candado agenda_citas en la barrera y lo suelta 1.5 s despues; las dos llamadas arrancan 0.3 s despues de la barrera
# y quedan esperando el mismo candado, asi que la ronda siempre prueba la carrera sin depender de que el sistema operativo las arranque a la vez. xd
# Cada sesion imprime su SPID para saber cual gano. Deja las salidas en $TMP/a.out, $TMP/b.out y $TMP/h.out y los codigos en a.rc, b.rc y h.rc xd
carrera_sql() {
    local trabajo="$1" llamada="$2" llamada_b="${3:-$2}" barrera
    barrera=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r')
    sesion() {
        local llamada="$1"
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
${trabajo}
IF CAST(GETDATE() AS time(3)) < CAST('${barrera}' AS time(3)) WAITFOR TIME '${barrera}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'SPID ' + CAST(@@SPID AS varchar(10));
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
    ( sesion "$llamada" > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( sesion "$llamada_b" > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait
}

# Evalua una carrera: exactamente un exito, el otro con uno de los errores $1 (expresion regular, p. ej. 51142|51143), con el Msg exacto, y que las dos
# sesiones esperaron juntas el candado de la agenda que retenia la tercera (titular del candado). Deja en GANADOR el SPID de la sesion con exito xd
# Devuelve 0 si todo coincide; si no, imprime el motivo y devuelve 1 xd
GANADOR=""
evaluar() {
    local err="$1" ronda="$2" etiqueta="$3"
    GANADOR=""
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
    grep -Eq "Msg (${err})," "$TMP/a.out" && E_A=1
    grep -Eq "Msg (${err})," "$TMP/b.out" && E_B=1
    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda ($etiqueta): interbloqueo (1205)"; return 1
    elif [ $((OK_A + OK_B)) -ne 1 ]; then
        echo "FALLA ronda $ronda ($etiqueta): debia haber exactamente un exito (A=$OK_A B=$OK_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; return 1
    elif [ $((E_A + E_B)) -ne 1 ] || { [ "$OK_A" -eq 1 ] && [ "$E_A" -eq 1 ]; } || { [ "$OK_B" -eq 1 ] && [ "$E_B" -eq 1 ]; }; then
        echo "FALLA ronda $ronda ($etiqueta): la otra sesion debia recibir uno de $err (A=$E_A B=$E_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; return 1
    elif ! awk -v h0="$H0" -v h1="$H1" -v a0="$A0" -v b0="$B0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        # Las dos sesiones deben arrancar con el candado ya tomado y antes de soltarlo; asi las dos esperaron el mismo candado xd
        echo "FALLA ronda $ronda ($etiqueta): las sesiones no esperaron juntas el candado (H0=$H0 A0=$A0 B0=$B0 H1=$H1), la ronda no probo concurrencia"; return 1
    fi
    if [ "$OK_A" -eq 1 ]; then GANADOR=$(grep "^SPID " "$TMP/a.out" | head -1 | awk '{print $2}' | tr -d '\r'); else GANADOR=$(grep "^SPID " "$TMP/b.out" | head -1 | awk '{print $2}' | tr -d '\r'); fi
    return 0
}

# Lee una sola fila de resultado como texto xd
una() { sql -h -1 -W -Q "SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON; $1" | head -1 | tr -d '\r'; }

for ronda in $(seq 1 "$RONDAS"); do
    RUN=$(( (RANDOM % 8900) + 1000 ))
    PREF="PruebaCons${RUN}"
    IDDOC="DOC-PCC-$(printf '%05d' $((RUN * 10 + 1)))"
    IDREC="REC-$(printf '%05d' $((RUN * 10 + 2)))"

    # Preparacion: un doctor, una recepcionista y tres pacientes con una cita en estado 2 con llegada, iniciada hace unas horas con el reloj real
    # (el procedimiento publico usa el reloj del servidor); la consulta de cada cita ya esta iniciada por el doctor xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @run int = ${RUN};
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PCC-' + CAST(@run AS varchar(4)) + '-%')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @room smallint, @doc int, @cta_doc int, @cta_rec int, @k int = 1;
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('C' + CAST(@run AS varchar(4)) + '1', N'Consultorio concurrencia consultas');
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'doctor'), '${IDDOC}', 'x');
SET @cta_doc = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES (@cta_doc, 'PCC-' + CAST(@run AS varchar(4)) + '-1', N'Prueba', N'${PREF}D', 'PRCC' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @doc = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador) VALUES (@doc, 'PCC' + CAST(@run AS varchar(4)) + '1', @esp, @esp);
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), '${IDREC}', 'x');
SET @cta_rec = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES (@cta_rec, 'PCC-' + CAST(@run AS varchar(4)) + '-2', N'Prueba', N'${PREF}R', 'PRCC' + CAST(@run AS char(4)) + '02HABCDEA0', '2020-01-01');
-- Inicio: la ultima media hora de la rejilla antes de (ahora menos 2 horas), restando 30 minutos por cita para no repetir horario xd
DECLARE @h datetime2(3) = DATEADD(hour, -2, SYSUTCDATETIME());
DECLARE @base datetime2(3) = DATEADD(minute, -(DATEPART(minute, @h) % 30), DATEADD(second, -DATEPART(second, @h), DATEADD(millisecond, -DATEPART(millisecond, @h), @h)));
WHILE @k <= 3
BEGIN
    DECLARE @pac int, @cita int, @ini datetime2(3) = DATEADD(minute, -30 * @k, @base), @folio varchar(20), @creacion datetime2(3);
    SET @creacion = DATEADD(day, -3, @ini);
    INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento) VALUES (N'Prueba', N'${PREF}P' + CAST(@k AS nvarchar(2)), '1990-01-01');
    SET @pac = SCOPE_IDENTITY();
    SET @folio = 'CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6);
    INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                          fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES (@folio, @pac, @doc, @esp, @room, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
            (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
            2, @ini, DATEADD(minute, 120, @ini), 0, NULL, @cta_doc, @creacion);
    SET @cita = SCOPE_IDENTITY();
    INSERT INTO dbo.llegada (id_cita, id_cuenta_registra, fecha_llegada, tipo_documento_identidad) VALUES (@cita, @cta_rec, @ini, 'ine');
    EXEC dbo.usp_iniciar_consulta @folio_cita = @folio, @identificador_doctor = '${IDDOC}';
    SET @k += 1;
END;
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA ronda $ronda: la preparacion fallo"; grep -E "Msg|error" "$TMP/setup.out" | head -5 | sed 's/^/  /'; FALLAS=$((FALLAS + 1)); continue
    fi
    FOLIO_SQL() { echo "(SELECT c.folio FROM dbo.cita AS c JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P$1')"; }
    REV_SQL() { echo "(SELECT CONVERT(varchar(18), CAST(r.version_fila AS binary(8)), 1) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita JOIN dbo.paciente AS p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P$1')"; }

    # Escenario A: dos autoguardados con la misma revision; cada sesion escribe su SPID en el diagnostico para saber cual gano xd
    GUARDA="EXEC dbo.usp_guardar_consulta @folio_cita = @f, @identificador_doctor = '${IDDOC}', @revision = @rv, @diagnostico = @dx, @tratamiento = N'Reposo', @duracion = N'3 dias', @desenlace = N'Alta', @medicamentos = @m, @servicios = N'[]';"
    PREP_A="DECLARE @f varchar(20) = $(FOLIO_SQL 1), @rv varchar(18) = $(REV_SQL 1), @dx nvarchar(100) = N'dx-spid-' + CAST(@@SPID AS nvarchar(10)), @m nvarchar(max) = N'[{\"text\":\"med-' + CAST(@@SPID AS nvarchar(10)) + N'\",\"instructions\":\"x\"}]';"
    carrera_sql "$PREP_A" "$GUARDA"
    FALLO_A=0
    evaluar 51142 "$ronda" "autoguardado doble" || FALLO_A=1
    if [ "$FALLO_A" -eq 0 ]; then
        RES=$(una "SELECT r.diagnostico + ' ' + CAST((SELECT COUNT(*) FROM dbo.partida_receta pr WHERE pr.id_receta = r.id_receta) AS varchar(5)) + ' ' + (SELECT TOP (1) pr.texto_medicamento FROM dbo.partida_receta pr WHERE pr.id_receta = r.id_receta) + ' ' + r.estado FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = $(FOLIO_SQL 1)")
        if [ "$RES" != "dx-spid-${GANADOR} 1 med-${GANADOR} in_progress" ]; then
            echo "FALLA ronda $ronda (autoguardado doble): contenido guardado = '$RES' (se esperaba el de la sesion ganadora $GANADOR)"; FALLO_A=1
        fi
    fi

    # Escenario B: un guardado y un cierre con la misma revision (la receta de la cita 2 ya tiene los campos completos desde la preparacion de abajo) xd
    sql > "$TMP/prep_b.out" 2>&1 -Q "SET QUOTED_IDENTIFIER ON; DECLARE @f varchar(20) = $(FOLIO_SQL 2), @rv varchar(18) = $(REV_SQL 2); EXEC dbo.usp_guardar_consulta @folio_cita = @f, @identificador_doctor = '${IDDOC}', @revision = @rv, @diagnostico = N'base', @tratamiento = N'Reposo', @duracion = N'3 dias', @desenlace = N'Alta', @medicamentos = N'[]', @servicios = N'[]';"
    PREP_B="DECLARE @f varchar(20) = $(FOLIO_SQL 2), @rv varchar(18) = $(REV_SQL 2);"
    GUARDA_B="EXEC dbo.usp_guardar_consulta @folio_cita = @f, @identificador_doctor = '${IDDOC}', @revision = @rv, @diagnostico = N'guardado', @tratamiento = N'Reposo', @duracion = N'3 dias', @desenlace = N'Alta', @medicamentos = N'[]', @servicios = N'[]';"
    CIERRA_B="EXEC dbo.usp_cerrar_consulta @folio_cita = @f, @identificador_doctor = '${IDDOC}', @revision = @rv, @ip_cliente = '10.20.30.40';"
    FALLO_B=0
    if [ "$FALLO_A" -eq 0 ]; then
        # La sesion A guarda y la B cierra, las dos con la misma revision xd
        carrera_sql "$PREP_B" "$GUARDA_B" "$CIERRA_B"
        evaluar "51142|51143" "$ronda" "guardado contra cierre" || FALLO_B=1
        if [ "$FALLO_B" -eq 0 ]; then
            RES=$(una "SELECT r.estado + ' ' + CAST(c.id_estado_cita AS varchar(3)) + ' ' + ISNULL(r.diagnostico, '') + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_historial_consulta h WHERE h.id_cita = c.id_cita AND h.desenlace_consulta = 'completed') AS varchar(3)) FROM dbo.receta AS r JOIN dbo.cita AS c ON c.id_cita = r.id_cita WHERE c.folio = $(FOLIO_SQL 2)")
            # Gano el cierre: receta emitida con el contenido del ultimo guardado aceptado ('base'), cita 6 y un historial, y el guardado recibio 51143;
            # gano el guardado: en curso, cita 2, sin historial, y el cierre recibio 51142 xd
            if [ "$RES" = "issued 6 base 1" ] && grep -q "Msg 51143," "$TMP/a.out"; then :
            elif [ "$RES" = "in_progress 2 guardado 0" ] && grep -q "Msg 51142," "$TMP/b.out"; then :
            else
                echo "FALLA ronda $ronda (guardado contra cierre): estado final = '$RES' o el error no corresponde al ganador"; FALLO_B=1
            fi
        fi
    fi

    # Escenario C: dos cierres con la misma revision (receta de la cita 3, completa) xd
    FALLO_C=0
    sql > "$TMP/prep_c.out" 2>&1 -Q "SET QUOTED_IDENTIFIER ON; DECLARE @f varchar(20) = $(FOLIO_SQL 3), @rv varchar(18) = $(REV_SQL 3); EXEC dbo.usp_guardar_consulta @folio_cita = @f, @identificador_doctor = '${IDDOC}', @revision = @rv, @diagnostico = N'dx', @tratamiento = N'Reposo', @duracion = N'3 dias', @desenlace = N'Alta', @medicamentos = N'[]', @servicios = N'[]';"
    PREP_C="DECLARE @f varchar(20) = $(FOLIO_SQL 3), @rv varchar(18) = $(REV_SQL 3);"
    LLAMADA_C="EXEC dbo.usp_cerrar_consulta @folio_cita = @f, @identificador_doctor = '${IDDOC}', @revision = @rv, @ip_cliente = '10.20.30.40';"
    carrera_sql "$PREP_C" "$LLAMADA_C"
    evaluar 51143 "$ronda" "cierre doble" || FALLO_C=1
    if [ "$FALLO_C" -eq 0 ]; then
        RES=$(una "SELECT CAST((SELECT COUNT(*) FROM dbo.receta r JOIN dbo.cita c ON c.id_cita = r.id_cita WHERE c.folio = $(FOLIO_SQL 3) AND r.estado = 'issued' AND r.folio LIKE 'RCT-%') AS varchar(3)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_historial_consulta h JOIN dbo.cita c ON c.id_cita = h.id_cita WHERE c.folio = $(FOLIO_SQL 3) AND h.desenlace_consulta = 'completed') AS varchar(3)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_estado_cita b JOIN dbo.cita c ON c.id_cita = b.id_cita WHERE c.folio = $(FOLIO_SQL 3) AND b.id_estado_cita_nuevo = 6) AS varchar(3)) + ' ' + CAST((SELECT c.id_estado_cita FROM dbo.cita c WHERE c.folio = $(FOLIO_SQL 3)) AS varchar(3))")
        if [ "$RES" != "1 1 1 6" ]; then
            echo "FALLA ronda $ronda (cierre doble): recetas emitidas, historial, bitacora y estado = '$RES' (se esperaba 1 1 1 6)"; FALLO_C=1
        fi
    fi

    if [ "$FALLO_A" -eq 0 ] && [ "$FALLO_B" -eq 0 ] && [ "$FALLO_C" -eq 0 ]; then
        echo "OK  ronda $ronda: autoguardado doble (un exito, un 51142, gana el contenido de la sesion ganadora), guardado contra cierre y cierre doble (un exito, un 51143, un folio y una fila de historial)"
    else
        FALLAS=$((FALLAS + 1))
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas en $RONDAS rondas"
    exit 1
fi
echo "TOTAL $RONDAS rondas OK, 0 FALLA"
