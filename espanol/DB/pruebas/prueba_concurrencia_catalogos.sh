#!/usr/bin/env bash
# Pruebas de concurrencia de los catalogos del administrador (SPEC-017), con dos sesiones de sqlcmd sobre una copia de prueba: xd
# 1) CA-11, por el envoltorio usp_registrar_ajuste_inventario: con existencia 5, dos sesiones aplican a la vez un ajuste a la baja de 3;
#    exactamente una tiene exito, la otra recibe 51048 y la existencia queda en 2, sin bajar nunca de cero, con un movimiento de ajuste.
#    La integridad la garantiza la restriccion ck_medicamento_existencia_no_negativa; el candado de la fila solo decide que error ve la aplicacion
#    (51048 y no 547), y una ronda sola lo detecta a veces, por eso son ocho rondas. xd
# 2) CA-03: una sesion agenda (retiene el candado agenda_citas y confirma una cita futura de la especialidad) mientras la otra desactiva la
#    especialidad; la desactivacion espera y recibe 51044, y la especialidad nunca queda inactiva con una cita futura. xd
# 3) D-73: una sesion crea un bloque de horario en un consultorio (con el mismo candado) mientras la otra lo desactiva: 51047 y consultorio activo. xd
# 2b) El candado agenda_citas de la desactivacion: con una tercera sesion que detiene la desactivacion a mitad de camino, un agendado que llega
#    en ese intervalo espera y encuentra la especialidad inactiva; sin el candado entraria una cita futura. xd
# 4) Dos altas simultaneas de especialidad con el mismo nombre: exactamente una tiene exito y la otra recibe 51043, nunca 2601 ni 2627. xd
# 5) D-104: desactivar la especialidad A mientras se quita B de la lista del servicio ligado a A y B; el protocolo de candados (agenda_citas primero)
#    las serializa y el servicio activo siempre conserva una liga vigente a una especialidad activa. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_catalogos.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Cada sesion abre su transaccion y retiene el candado un segundo antes de confirmar, para que la carrera sea real. Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta. No desactiva disparadores ni restricciones;
# cada ronda crea su propio medicamento (prefijo PruebaCatC) y usa un numero de corrida nuevo. xd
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
RONDAS=8
FALLAS=0

for ronda in $(seq 1 "$RONDAS"); do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCatC${RUN}"

    # Preparacion: un medicamento con existencia 5 por una entrada xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF EXISTS (SELECT 1 FROM dbo.medicamento WHERE nombre = N'${PREF}')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @adm int = (SELECT cu.id_cuenta_usuario FROM dbo.cuenta_usuario AS cu JOIN dbo.rol AS r ON r.id_rol = cu.id_rol
                    WHERE cu.identificador_institucional = 'ADM-00001' AND r.codigo = 'administrator' AND cu.activo = 1);
DECLARE @med int;
INSERT INTO dbo.medicamento (nombre, presentacion, unidad_venta, precio_unitario, existencia, clase_dispensacion, requiere_receta, es_antibiotico, activo)
VALUES (N'${PREF}', N'Tabletas', N'caja', 10.00, 0, 'VI', 0, 0, 1);
SET @med = SCOPE_IDENTITY();
EXEC dbo.usp_aplicar_movimiento_inventario @id_medicamento = @med, @tipo_movimiento = 'entry', @cantidad = 5, @id_cuenta_actor = @adm;
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi

    # Barrera comun: hora del servidor mas 5 s, calculada una vez, para que ambas sesiones arranquen juntas xd
    BARRERA=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 3, GETDATE()), 114)" | head -1 | tr -d '\r')
    ajustar() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @med int = (SELECT id_medicamento FROM dbo.medicamento WHERE nombre = N'${PREF}');
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
-- La ganadora retiene el candado de la fila un segundo antes de confirmar: la perdedora, que arranca en la misma barrera, debe esperarla xd
BEGIN TRANSACTION;
EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = 'ADM-00001', @id_medicamento = @med, @cantidad = -3, @motivo = N'Merma de la prueba';
WAITFOR DELAY '00:00:01';
COMMIT TRANSACTION;
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
    }
    ( ajustar > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( ajustar > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait

    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    RA=$(cat "$TMP/a.rc"); RB=$(cat "$TMP/b.rc")
    marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }
    A0=$(marca "$TMP/a.out" T0); A1=$(marca "$TMP/a.out" T1); B0=$(marca "$TMP/b.out" T0); B1=$(marca "$TMP/b.out" T1)
    [ -n "$A0" ] && [ -n "$B0" ] || { echo "FALLA ronda $ronda: faltan las marcas de tiempo de arranque"; FALLAS=$((FALLAS + 1)); continue; }

    # Resultado: exactamente una sesion con exito (imprime T1) y otra con el error 51048 xd
    OK_A=0; OK_B=0
    grep -q "^T1 " "$TMP/a.out" && [ "$RA" -eq 0 ] && OK_A=1
    grep -q "^T1 " "$TMP/b.out" && [ "$RB" -eq 0 ] && OK_B=1
    E_A=0; E_B=0
    grep -q "Msg 51048," "$TMP/a.out" && E_A=1
    grep -q "Msg 51048," "$TMP/b.out" && E_B=1
    RES=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(m.existencia AS varchar(8)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.movimiento_inventario v WHERE v.id_medicamento = m.id_medicamento AND v.tipo_movimiento = 'adjustment') AS varchar(8)) + ' ' + CAST((SELECT SUM(v.cantidad) FROM dbo.movimiento_inventario v WHERE v.id_medicamento = m.id_medicamento) AS varchar(8)) FROM dbo.medicamento m WHERE m.nombre = N'${PREF}'" | head -1 | tr -d '\r')
    EXIST=$(echo "$RES" | awk '{print $1}'); AJUSTES=$(echo "$RES" | awk '{print $2}'); SUMA=$(echo "$RES" | awk '{print $3}')

    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda: interbloqueo (1205)"; FALLAS=$((FALLAS + 1))
    elif [ $((OK_A + OK_B)) -ne 1 ]; then
        echo "FALLA ronda $ronda: debia haber exactamente un exito (A=$OK_A B=$OK_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif [ $((E_A + E_B)) -ne 1 ] || { [ "$OK_A" -eq 1 ] && [ "$E_A" -eq 1 ]; } || { [ "$OK_B" -eq 1 ] && [ "$E_B" -eq 1 ]; }; then
        echo "FALLA ronda $ronda: la otra sesion debia recibir 51048 (A=$E_A B=$E_B)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif [ "$EXIST" != "2" ] || [ "$AJUSTES" != "1" ] || [ "$SUMA" != "2" ]; then
        echo "FALLA ronda $ronda: existencia=$EXIST ajustes=$AJUSTES suma=$SUMA (se esperaba 2, 1 y 2)"; FALLAS=$((FALLAS + 1))
    elif ! { [ "$OK_A" -eq 1 ] && awk -v b0="$B0" -v a1="${A1:-0}" 'BEGIN { exit !(b0 < a1) }'; } && ! { [ "$OK_B" -eq 1 ] && awk -v a0="$A0" -v b1="${B1:-0}" 'BEGIN { exit !(a0 < b1) }'; }; then
        # T1 de la ganadora se imprime despues de confirmar; la perdedora (sin T1, sqlcmd -b se detiene en el error) debe haber arrancado antes xd
        echo "FALLA ronda $ronda: la sesion perdedora no arranco antes de que terminara la ganadora, la ronda no probo concurrencia"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  ronda $ronda: un exito, un 51048, existencia 2 y un solo movimiento de ajuste"
    fi
done

# Hora del servidor mas tres segundos, para que dos sesiones arranquen juntas xd
barrera() { sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 3, GETDATE()), 114)" | head -1 | tr -d '\r'; }

# Parte 2 y 3: una sesion retiene el candado de la agenda y confirma; la otra, 0.7 s despues, intenta desactivar xd
for caso in especialidad consultorio; do
  for ronda in 1 2; do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCatD${RUN}"
    # Preparacion: especialidad (activa), consultorio, doctor de medicina general y paciente propios xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF EXISTS (SELECT 1 FROM dbo.especialidad WHERE nombre = N'${PREF}')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @cod char(3) = 'TAA';
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @cod)
    SET @cod = 'T' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
DECLARE @esp smallint, @mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES (N'${PREF}', @cod, 300.00, 1);
SET @esp = SCOPE_IDENTITY();
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('D${RUN}', N'${PREF} consultorio');
DECLARE @emp int, @cta int;
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRD-${RUN}', N'Prueba', N'${PREF}', 'PRUD${RUN}01HABCDEA0', '2020-01-01');
SET @emp = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador) VALUES (@emp, 'PRD${RUN}', @mge, @mge);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'cd${RUN}@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@cta, N'Prueba', N'${PREF}', '1990-01-01', 'PRUE${RUN}01HABCDEA0');
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA $caso ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    BARRERA=$(barrera)
    if [ "$caso" = "especialidad" ]; then
        ALTA="DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}'), @emp int = (SELECT id_empleado FROM dbo.empleado WHERE numero_empleado = 'PRD-${RUN}');
DECLARE @pac int = (SELECT p.id_paciente FROM dbo.paciente p JOIN dbo.cuenta_usuario cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE cu.correo_acceso = 'cd${RUN}@prueba.local');
DECLARE @cta int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE correo_acceso = 'cd${RUN}@prueba.local');
DECLARE @room smallint = (SELECT id_consultorio FROM dbo.consultorio WHERE codigo = 'D${RUN}');
DECLARE @ini datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 10, SYSUTCDATETIME()) AS date) AS datetime2(3)));
DECLARE @cre datetime2(3) = DATEADD(day, -1, SYSUTCDATETIME());
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita, fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @emp, @esp, @room, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC), 2, @ini, DATEADD(minute, 120, @ini), 300.00, DATEADD(hour, 8, @cre), @cta, @cre);"
        INTENTO="DECLARE @x smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}'); EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = 'ADM-00001', @id_especialidad = @x, @activo = 0;"
        CODIGO=51044
    else
        ALTA="DECLARE @emp int = (SELECT id_empleado FROM dbo.empleado WHERE numero_empleado = 'PRD-${RUN}'), @room smallint = (SELECT id_consultorio FROM dbo.consultorio WHERE codigo = 'D${RUN}');
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, fecha_vigencia_fin, id_cuenta_creacion)
VALUES (@emp, (SELECT id_turno FROM dbo.turno WHERE codigo = 'morning'), 1, '07:00', '14:00', @room, CAST(SYSUTCDATETIME() AS date), NULL, (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001'));"
        INTENTO="DECLARE @x smallint = (SELECT id_consultorio FROM dbo.consultorio WHERE codigo = 'D${RUN}'); EXEC dbo.usp_cambiar_estado_consultorio @identificador_administrador = 'ADM-00001', @id_consultorio = @x, @activo = 0;"
        CODIGO=51047
    fi
    ( sql > "$TMP/a.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
DECLARE @rc int;
EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
IF @rc < 0 THROW 50002, N'No se obtuvo el candado de la agenda', 1;
${ALTA}
WAITFOR DELAY '00:00:02';
COMMIT TRANSACTION;
PRINT 'A_CONFIRMADA';
SQL
      echo $? > "$TMP/a.rc" ) &
    ( sql > "$TMP/b.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.700';
${INTENTO}
PRINT 'B_DESACTIVADA';
SQL
      echo $? > "$TMP/b.rc" ) &
    wait
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA $caso ronda $ronda: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    ESTADO=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(e.activo AS varchar(1)) FROM dbo.especialidad e WHERE e.nombre = N'${PREF}'" | head -1 | tr -d '\r')
    ACTIVO_CONS=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(c.activo AS varchar(1)) FROM dbo.consultorio c WHERE c.codigo = 'D${RUN}'" | head -1 | tr -d '\r')
    if ! grep -q "A_CONFIRMADA" "$TMP/a.out"; then
        echo "FALLA $caso ronda $ronda: la sesion que agenda no confirmo"; sed 's/^/  A: /' "$TMP/a.out"; FALLAS=$((FALLAS + 1))
    elif grep -q "B_DESACTIVADA" "$TMP/b.out"; then
        echo "FALLA $caso ronda $ronda: la desactivacion no espero el candado de la agenda y se aplico (especialidad=$ESTADO consultorio=$ACTIVO_CONS)"; FALLAS=$((FALLAS + 1))
    elif ! grep -q "Msg ${CODIGO}," "$TMP/b.out"; then
        echo "FALLA $caso ronda $ronda: se esperaba $CODIGO"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif [ "$caso" = "especialidad" ] && [ "$ESTADO" != "1" ]; then
        echo "FALLA $caso ronda $ronda: la especialidad quedo inactiva con una cita futura"; FALLAS=$((FALLAS + 1))
    elif [ "$caso" = "consultorio" ] && [ "$ACTIVO_CONS" != "1" ]; then
        echo "FALLA $caso ronda $ronda: el consultorio quedo inactivo con un bloque vigente"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  $caso ronda $ronda: la desactivacion espero al agendado y recibio $CODIGO"
    fi
  done
done

# Parte 2b: el candado agenda_citas de la desactivacion. Una tercera sesion bloquea la lectura de tecnico, que la desactivacion hace despues de
# contar citas; mientras espera, una sesion agenda (pide el mismo candado, comprueba que la especialidad siga activa y confirma una cita).
# Con el candado la cita espera y no se crea; sin el, la cita entra y la especialidad queda inactiva con una cita futura. xd
for ronda in 1 2; do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCatL${RUN}"
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF EXISTS (SELECT 1 FROM dbo.especialidad WHERE nombre = N'${PREF}')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @cod char(3) = 'RAA';
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @cod)
    SET @cod = 'R' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26);
DECLARE @mge smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES (N'${PREF}', @cod, 300.00, 1);
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('L${RUN}', N'${PREF} consultorio');
DECLARE @emp int, @cta int;
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRL-${RUN}', N'Prueba', N'${PREF}', 'PRUL${RUN}01HABCDEA0', '2020-01-01');
SET @emp = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador) VALUES (@emp, 'PRL${RUN}', @mge, @mge);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'cl${RUN}@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@cta, N'Prueba', N'${PREF}', '1990-01-01', 'PRUM${RUN}01HABCDEA0');
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA candado ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    BARRERA=$(barrera)
    # Cada sesion deja una marca de hora del servidor (SYSDATETIME, formato 114) para probar el orden: el candado de tecnico debe estar tomado
    # ANTES de que la desactivacion empiece. Se revisa el estado de salida y la salida de las tres sesiones xd
    ( sql > "$TMP/x.out" 2>&1 <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
SELECT COUNT(*) FROM dbo.tecnico WITH (TABLOCKX, HOLDLOCK);
PRINT 'X_TOMADA ' + CONVERT(varchar(12), SYSDATETIME(), 114);
WAITFOR DELAY '00:00:03';
COMMIT TRANSACTION;
PRINT 'X_LIBERADA';
SQL
      ) &
    PID_X=$!
    ( sql > "$TMP/b.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.500';
DECLARE @x smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}');
PRINT 'B_INICIO ' + CONVERT(varchar(12), SYSDATETIME(), 114);
EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = 'ADM-00001', @id_especialidad = @x, @activo = 0;
PRINT 'B_DESACTIVADA';
SQL
      ) &
    PID_B=$!
    ( sql > "$TMP/a.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:01.500';
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}'), @emp int = (SELECT id_empleado FROM dbo.empleado WHERE numero_empleado = 'PRL-${RUN}');
DECLARE @pac int = (SELECT p.id_paciente FROM dbo.paciente p JOIN dbo.cuenta_usuario cu ON cu.id_cuenta_usuario = p.id_cuenta_usuario WHERE cu.correo_acceso = 'cl${RUN}@prueba.local');
DECLARE @cta int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE correo_acceso = 'cl${RUN}@prueba.local');
DECLARE @room smallint = (SELECT id_consultorio FROM dbo.consultorio WHERE codigo = 'L${RUN}');
DECLARE @ini datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 10, SYSUTCDATETIME()) AS date) AS datetime2(3)));
DECLARE @cre datetime2(3) = DATEADD(minute, -5, SYSUTCDATETIME()), @rc int;
BEGIN TRANSACTION;
EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
IF @rc < 0 THROW 50002, N'No se obtuvo el candado de la agenda', 1;
IF (SELECT activo FROM dbo.especialidad WHERE id_especialidad = @esp) = 1
BEGIN
    INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita, fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
    VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @emp, @esp, @room, (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
            (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC), 1, @ini, DATEADD(minute, 120, @ini), 300.00, DATEADD(hour, 8, @cre), @cta, @cre);
    PRINT 'CITA_AGENDADA';
END
ELSE PRINT 'ESPECIALIDAD_INACTIVA';
COMMIT TRANSACTION;
SQL
      ) &
    PID_A=$!
    wait "$PID_X"; ST_X=$?
    wait "$PID_B"; ST_B=$?
    wait "$PID_A"; ST_A=$?
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/x.out"; then
        echo "FALLA candado ronda $ronda: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    if [ "$ST_X" -ne 0 ] || [ "$ST_B" -ne 0 ] || [ "$ST_A" -ne 0 ] || ! grep -q "X_LIBERADA" "$TMP/x.out"; then
        echo "FALLA candado ronda $ronda: una sesion termino con error (estados X=$ST_X B=$ST_B A=$ST_A)"
        sed 's/^/  X: /' "$TMP/x.out"; sed 's/^/  B: /' "$TMP/b.out"; sed 's/^/  A: /' "$TMP/a.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    HORA_X=$(sed -n 's/^X_TOMADA //p' "$TMP/x.out" | head -1 | tr -d '\r ')
    HORA_B=$(sed -n 's/^B_INICIO //p' "$TMP/b.out" | head -1 | tr -d '\r ')
    # Las horas tienen el mismo formato (hh:mm:ss:mmm), asi que la comparacion de texto ordena; una ronda que cruce la medianoche falla y se repite xd
    if [ -z "$HORA_X" ] || [ -z "$HORA_B" ] || [[ ! "$HORA_X" < "$HORA_B" ]]; then
        echo "FALLA candado ronda $ronda: el candado de tecnico no estaba tomado antes de empezar la desactivacion (X_TOMADA=${HORA_X:-falta} B_INICIO=${HORA_B:-falta})"; FALLAS=$((FALLAS + 1)); continue
    fi
    INCOHERENTE=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.especialidad e WHERE e.nombre = N'${PREF}' AND e.activo = 0 AND EXISTS (SELECT 1 FROM dbo.cita c WHERE c.id_especialidad = e.id_especialidad AND c.id_estado_cita IN (1, 2) AND c.fecha_inicio > SYSUTCDATETIME())" | head -1 | tr -d '\r')
    if ! grep -q "B_DESACTIVADA" "$TMP/b.out"; then
        echo "FALLA candado ronda $ronda: la desactivacion no se aplico"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif [ "$INCOHERENTE" != "0" ] || grep -q "CITA_AGENDADA" "$TMP/a.out"; then
        echo "FALLA candado ronda $ronda: la especialidad quedo inactiva con una cita futura (el agendado entro durante la desactivacion)"; FALLAS=$((FALLAS + 1))
    elif ! grep -q "ESPECIALIDAD_INACTIVA" "$TMP/a.out"; then
        echo "FALLA candado ronda $ronda: el agendado no vio la especialidad inactiva"; sed 's/^/  A: /' "$TMP/a.out"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  candado ronda $ronda: el agendado espero la desactivacion y encontro la especialidad inactiva"
    fi
done

# Parte 4: dos altas simultaneas de especialidades con el mismo nombre y codigos distintos. Una tercera sesion toma un candado compartido de la
# tabla (no estorba la lectura de la comprobacion previa, pero si la insercion) y no lo suelta hasta ver, en sys.dm_exec_requests, que las dos
# altas esperan el candado de insercion (IX; la segunda se forma tras la primera): asi las dos pasaron la comprobacion de existencia antes de que ninguna insertara y la llave duplicada
# (2601/2627 traducida a 51043) es la unica que puede rechazar a la segunda. Las altas esperan un segundo despues de la barrera para que el
# candado ya este tomado, y las marcas de hora lo comprueban xd
for ronda in 1 2 3; do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCatN${RUN}"
    CODS=$(sql -h -1 -W -Q "SET NOCOUNT ON; DECLARE @a char(3) = 'SAA', @b char(3) = 'TAA'; WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @a) SET @a = 'S' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26); WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @b) SET @b = 'T' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26); SELECT @a + ' ' + @b" | head -1 | tr -d '\r')
    COD1="${CODS%% *}"; COD2="${CODS##* }"
    if [ -z "$COD1" ] || [ -z "$COD2" ] || [ "$COD1" = "$COD2" ]; then
        echo "FALLA alta ronda $ronda: no se obtuvieron dos codigos distintos sin usar ($CODS)"; FALLAS=$((FALLAS + 1)); continue
    fi
    BARRERA=$(barrera)
    alta() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:01';
PRINT 'ALTA_INICIO ' + CONVERT(varchar(12), SYSDATETIME(), 114);
EXEC dbo.usp_crear_especialidad @identificador_administrador = 'ADM-00001', @nombre = N'${PREF}', @codigo = '$1', @precio = 100.00;
PRINT 'ALTA_CONFIRMADA';
SQL
    }
    ( sql > "$TMP/x.out" 2>&1 <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
SELECT COUNT(*) FROM dbo.especialidad WITH (TABLOCK, HOLDLOCK);
PRINT 'X_TOMADA ' + CONVERT(varchar(12), SYSDATETIME(), 114);
DECLARE @n int = 0, @t int = 0;
WHILE @t < 200
BEGIN
    SELECT @n = COUNT(*) FROM sys.dm_exec_requests WHERE session_id <> @@SPID AND database_id = DB_ID() AND wait_type = 'LCK_M_IX';
    IF @n >= 2 BREAK;
    WAITFOR DELAY '00:00:00.100';
    SET @t += 1;
END;
IF @n >= 2 PRINT 'AMBAS_BLOQUEADAS'; ELSE PRINT 'NO_BLOQUEADAS ' + CAST(@n AS varchar(10));
COMMIT TRANSACTION;
PRINT 'X_LIBERADA';
SQL
      ) &
    PID_X=$!
    ( alta "$COD1" > "$TMP/a.out" 2>&1 ) &
    PID_A=$!
    ( alta "$COD2" > "$TMP/b.out" 2>&1 ) &
    PID_B=$!
    wait "$PID_X"; ST_X=$?
    wait "$PID_A"; ST_A=$?
    wait "$PID_B"; ST_B=$?
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/x.out"; then
        echo "FALLA alta ronda $ronda: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    if [ "$ST_X" -ne 0 ] || ! grep -q "X_TOMADA" "$TMP/x.out" || ! grep -q "AMBAS_BLOQUEADAS" "$TMP/x.out" || ! grep -q "X_LIBERADA" "$TMP/x.out"; then
        echo "FALLA alta ronda $ronda: la sesion del candado no confirmo que las dos altas esperaban la insercion (estado X=$ST_X)"; sed 's/^/  X: /' "$TMP/x.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    HORA_X=$(sed -n 's/^X_TOMADA //p' "$TMP/x.out" | head -1 | tr -d '\r ')
    HORA_A=$(sed -n 's/^ALTA_INICIO //p' "$TMP/a.out" | head -1 | tr -d '\r ')
    HORA_B=$(sed -n 's/^ALTA_INICIO //p' "$TMP/b.out" | head -1 | tr -d '\r ')
    if [ -z "$HORA_X" ] || [ -z "$HORA_A" ] || [ -z "$HORA_B" ] || [[ ! "$HORA_X" < "$HORA_A" ]] || [[ ! "$HORA_X" < "$HORA_B" ]]; then
        echo "FALLA alta ronda $ronda: el candado no estaba tomado antes de las altas (X=${HORA_X:-falta} A=${HORA_A:-falta} B=${HORA_B:-falta})"; FALLAS=$((FALLAS + 1)); continue
    fi
    OK_N=$(cat "$TMP/a.out" "$TMP/b.out" | grep -c "ALTA_CONFIRMADA")
    E51043=$(cat "$TMP/a.out" "$TMP/b.out" | grep -c "Msg 51043,")
    CRUDO=$(cat "$TMP/a.out" "$TMP/b.out" | grep -cE "Msg (2601|2627),")
    FILAS=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.especialidad WHERE nombre = N'${PREF}'" | head -1 | tr -d '\r')
    ESTADOS=$(( (ST_A == 0 ? 1 : 0) + (ST_B == 0 ? 1 : 0) ))
    if [ "$OK_N" -ne 1 ] || [ "$E51043" -ne 1 ] || [ "$CRUDO" -ne 0 ] || [ "$FILAS" != "1" ] || [ "$ESTADOS" -ne 1 ]; then
        echo "FALLA alta ronda $ronda: altas=$OK_N 51043=$E51043 llave_cruda=$CRUDO filas=$FILAS salidas_sin_error=$ESTADOS (se esperaba 1, 1, 0, 1 y 1)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  alta ronda $ronda: con las dos altas bloqueadas tras la comprobacion previa, una alta, un 51043 y una sola fila"
    fi
done

# Parte 5 (D-104): desactivar la especialidad A mientras se quita B de la lista del mismo servicio, ligado a A y a B. Un protocolo unico de
# candados lo serializa: agenda_citas es el primer candado de la desactivacion y de todo cambio de ligas, estado o ambito de un servicio. Una tercera
# sesion retiene agenda_citas hasta ver, en sys.dm_exec_requests, que las dos sesiones esperan ese candado (APPLICATION); luego las dos corren una
# tras otra, en el orden en que llegaron (las rondas alternan quien llega primero). Si gana la desactivacion, la edicion recibe 51045 (A ya esta
# inactiva y se agregaria de nuevo); si gana la edicion, la desactivacion recibe 51044 (A seria la unica liga). Invariante en cada ronda: el servicio
# activo de especialidad conserva una liga vigente a una especialidad activa. Sin el protocolo, ambas podian tener exito y dejarlo sin ninguna xd
for ronda in 1 2 3 4; do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCatE${RUN}"
    CODS=$(sql -h -1 -W -Q "SET NOCOUNT ON; DECLARE @a char(3) = 'RAA', @b char(3) = 'RBA'; WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @a) SET @a = 'R' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26); WHILE @b = @a OR EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional IN (@a, @b)) SET @b = 'R' + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26); SELECT @a + ' ' + @b" | head -1 | tr -d '\r')
    COD1="${CODS%% *}"; COD2="${CODS##* }"
    if [ -z "$COD1" ] || [ -z "$COD2" ] || [ "$COD1" = "$COD2" ]; then
        echo "FALLA ligas ronda $ronda: no se obtuvieron dos codigos distintos ($CODS)"; FALLAS=$((FALLAS + 1)); continue
    fi
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
EXEC dbo.usp_crear_especialidad @identificador_administrador = 'ADM-00001', @nombre = N'${PREF}A', @codigo = '${COD1}', @precio = 100.00;
EXEC dbo.usp_crear_especialidad @identificador_administrador = 'ADM-00001', @nombre = N'${PREF}B', @codigo = '${COD2}', @precio = 100.00;
DECLARE @a smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}A'), @b smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}B');
DECLARE @l nvarchar(40) = N'[' + CAST(@a AS nvarchar(5)) + N',' + CAST(@b AS nvarchar(5)) + N']';
EXEC dbo.usp_crear_servicio @identificador_administrador = 'ADM-00001', @nombre = N'${PREF}S', @precio = 50.00, @ambito = 'specialty', @ids_especialidad = @l;
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA ligas ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    BARRERA=$(barrera)
    # Rondas impares: la desactivacion llega primero (1 s); pares: llega primero la edicion. Ambas esperan el candado de la tercera sesion xd
    if [ $((ronda % 2)) -eq 1 ]; then RETARDO_D="00:00:01"; RETARDO_E="00:00:01.800"; else RETARDO_D="00:00:01.800"; RETARDO_E="00:00:01"; fi
    ( sql > "$TMP/x.out" 2>&1 <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
DECLARE @rc int;
BEGIN TRANSACTION;
EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 15000;
IF @rc < 0 THROW 50002, N'No se obtuvo el candado de la agenda', 1;
PRINT 'X_TOMADA ' + CONVERT(varchar(12), SYSDATETIME(), 114);
DECLARE @n int = 0, @t int = 0;
WHILE @t < 150
BEGIN
    SELECT @n = COUNT(*) FROM sys.dm_exec_requests WHERE session_id <> @@SPID AND database_id = DB_ID() AND wait_type = 'LCK_M_X' AND wait_resource LIKE 'APPLICATION%';
    IF @n >= 2 BREAK;
    WAITFOR DELAY '00:00:00.100';
    SET @t += 1;
END;
IF @n >= 2 PRINT 'AMBAS_ESPERANDO'; ELSE PRINT 'NO_ESPERAN ' + CAST(@n AS varchar(10));
COMMIT TRANSACTION;
PRINT 'X_LIBERADA';
SQL
      ) &
    PID_X=$!
    ( sql > "$TMP/d.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '${RETARDO_D}';
DECLARE @a smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}A');
PRINT 'D_INICIO ' + CONVERT(varchar(12), SYSDATETIME(), 114);
EXEC dbo.usp_cambiar_estado_especialidad @identificador_administrador = 'ADM-00001', @id_especialidad = @a, @activo = 0;
PRINT 'D_CONFIRMADA';
SQL
      ) &
    PID_D=$!
    ( sql > "$TMP/e.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '${RETARDO_E}';
DECLARE @a smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}A'), @s smallint = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'${PREF}S');
DECLARE @l nvarchar(20) = N'[' + CAST(@a AS nvarchar(5)) + N']';
PRINT 'E_INICIO ' + CONVERT(varchar(12), SYSDATETIME(), 114);
EXEC dbo.usp_editar_servicio @identificador_administrador = 'ADM-00001', @id_servicio = @s, @ids_especialidad = @l;
PRINT 'E_CONFIRMADA';
SQL
      ) &
    PID_E=$!
    wait "$PID_X"; ST_X=$?
    wait "$PID_D"; ST_D=$?
    wait "$PID_E"; ST_E=$?
    if grep -q "BARRERA PERDIDA" "$TMP/x.out" "$TMP/d.out" "$TMP/e.out"; then
        echo "FALLA ligas ronda $ronda: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    if [ "$ST_X" -ne 0 ] || ! grep -q "X_TOMADA" "$TMP/x.out" || ! grep -q "AMBAS_ESPERANDO" "$TMP/x.out" || ! grep -q "X_LIBERADA" "$TMP/x.out"; then
        echo "FALLA ligas ronda $ronda: la sesion del candado no confirmo que las dos sesiones esperaban agenda_citas (estado X=$ST_X)"; sed 's/^/  X: /' "$TMP/x.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    HORA_X=$(sed -n 's/^X_TOMADA //p' "$TMP/x.out" | head -1 | tr -d '\r ')
    HORA_D=$(sed -n 's/^D_INICIO //p' "$TMP/d.out" | head -1 | tr -d '\r ')
    HORA_E=$(sed -n 's/^E_INICIO //p' "$TMP/e.out" | head -1 | tr -d '\r ')
    if [ -z "$HORA_X" ] || [ -z "$HORA_D" ] || [ -z "$HORA_E" ] || [[ ! "$HORA_X" < "$HORA_D" ]] || [[ ! "$HORA_X" < "$HORA_E" ]]; then
        echo "FALLA ligas ronda $ronda: el candado no estaba tomado antes de las dos sesiones (X=${HORA_X:-falta} D=${HORA_D:-falta} E=${HORA_E:-falta})"; FALLAS=$((FALLAS + 1)); continue
    fi
    D_OK=0; E_OK=0; D_E=0; E_E=0
    grep -q "^D_CONFIRMADA" "$TMP/d.out" && [ "$ST_D" -eq 0 ] && D_OK=1
    grep -q "^E_CONFIRMADA" "$TMP/e.out" && [ "$ST_E" -eq 0 ] && E_OK=1
    grep -q "Msg 51044," "$TMP/d.out" && D_E=1
    grep -q "Msg 51045," "$TMP/e.out" && E_E=1
    # Invariante: el servicio activo de especialidad tiene una liga vigente (activa, sin retiro) a una especialidad activa
    INV=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.servicio s WHERE s.nombre = N'${PREF}S' AND s.activo = 1 AND s.ambito = 'specialty' AND NOT EXISTS (SELECT 1 FROM dbo.especialidad_servicio es JOIN dbo.especialidad e ON e.id_especialidad = es.id_especialidad WHERE es.id_servicio = s.id_servicio AND es.activo = 1 AND es.fecha_retiro IS NULL AND e.activo = 1)" | head -1 | tr -d '\r')
    ESTADO_A=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(activo AS varchar(1)) FROM dbo.especialidad WHERE nombre = N'${PREF}A'" | head -1 | tr -d '\r')
    if grep -qE "Msg 1205," "$TMP/d.out" "$TMP/e.out"; then
        echo "FALLA ligas ronda $ronda: interbloqueo (1205)"; FALLAS=$((FALLAS + 1))
    elif [ "$INV" != "0" ]; then
        echo "FALLA ligas ronda $ronda: el servicio activo quedo sin una liga vigente a una especialidad activa (D_OK=$D_OK E_OK=$E_OK)"; sed 's/^/  D: /' "$TMP/d.out"; sed 's/^/  E: /' "$TMP/e.out"; FALLAS=$((FALLAS + 1))
    elif [ "$D_OK" -eq 1 ] && [ "$E_OK" -eq 0 ] && [ "$E_E" -eq 1 ] && [ "$ST_E" -ne 0 ] && [ "$ESTADO_A" = "0" ]; then
        echo "OK  ligas ronda $ronda: gano la desactivacion, la edicion recibio 51045 y el servicio conserva la liga de B"
    elif [ "$E_OK" -eq 1 ] && [ "$D_OK" -eq 0 ] && [ "$D_E" -eq 1 ] && [ "$ST_D" -ne 0 ] && [ "$ESTADO_A" = "1" ]; then
        echo "OK  ligas ronda $ronda: gano la edicion, la desactivacion recibio 51044 y A sigue activa"
    else
        echo "FALLA ligas ronda $ronda: resultado inesperado (D_OK=$D_OK E_OK=$E_OK 51044=$D_E 51045=$E_E estados D=$ST_D E=$ST_E A_activa=$ESTADO_A)"; sed 's/^/  D: /' "$TMP/d.out"; sed 's/^/  E: /' "$TMP/e.out"; FALLAS=$((FALLAS + 1))
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas"
    exit 1
fi
echo "TOTAL $RONDAS rondas de existencia y las rondas de agenda, de altas y de ligas OK, 0 FALLA"
