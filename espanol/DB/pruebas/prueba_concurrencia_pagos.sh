#!/usr/bin/env bash
# Prueba de concurrencia del pago simulado (SPEC-012 CA-04, CA-07 y CA-08, modulo M3): dos sesiones contra la misma cita a la vez, con una tercera sesion que
# retiene el candado agenda_citas para que las dos esten dentro del procedimiento cuando se libera. Escenarios: C1 pago contra pago con llaves distintas,
# C2 pago contra pago con la misma llave, C3 pago contra barrido (tres rondas: el plazo vence antes de soltar el candado, unos 250 ms despues y 3 s despues),
# C4 pago contra cancelacion del paciente (tres rondas) y C5 barrido contra barrido. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_pagos.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta. La bitacora de estados es de solo insercion (RN-17):
# la prueba no desactiva disparadores ni borra filas; cada ronda usa un numero de corrida nuevo (prefijo PruebaPagoC). xd
# Las sesiones de barrido llaman a usp_ejecutar_barridos con un EXEC simple y la ronda se juzga por el estado de las tablas: otros modulos pueden agregarle
# columnas al resultado. Las sesiones de pago usan la cuenta propia del paciente, como la aplicacion. TC-03 (d), el 51010 con el candado ocupado, tambien va aqui. xd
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

nuevo_guid() { uuidgen 2>/dev/null || python3 -c 'import uuid; print(uuid.uuid4())'; }
# Segundos del dia de una marca "T0 2027-03-03 12:00:00.123" xd
marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }

# Escenarios y rondas: nombre y desplazamiento del plazo respecto de la barrera, en milisegundos (solo C3) xd
ESCENARIOS="C1 C2 C3a C3b C3c C4a C4b C4c C5"
FALLAS=0
GANA=""
TOTAL=0

for esc in $ESCENARIOS; do
    TOTAL=$((TOTAL + 1))
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaPagoC${RUN}"
    # Barrera comun: hora del servidor mas 8 s (para que la preparacion termine antes), calculada una vez, en hora local para WAITFOR y en UTC para el plazo xd
    BARRERA=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 8, GETDATE()), 114) + ' ' + CONVERT(varchar(30), DATEADD(second, 8, SYSUTCDATETIME()), 121)" | head -1 | tr -d '\r')
    BAR_LOCAL="${BARRERA%% *}"; BAR_UTC="${BARRERA#* }"
    # El plazo L de cada escenario: la sesion que retiene suelta el candado 1.5 s despues de la barrera (H1) y las sesiones arrancan 0.3 s despues de ella xd
    case "$esc" in
        C3a) CREACION="DATEADD(hour, -8, DATEADD(millisecond, 1000, CAST('${BAR_UTC}' AS datetime2(3))))" ;;   # L = barrera + 1.0 s: vence antes de soltar el candado
        C3b) CREACION="DATEADD(hour, -8, DATEADD(millisecond, 1750, CAST('${BAR_UTC}' AS datetime2(3))))" ;;   # L = barrera + 1.75 s: unos 250 ms despues de soltarlo
        C3c) CREACION="DATEADD(hour, -8, DATEADD(millisecond, 4500, CAST('${BAR_UTC}' AS datetime2(3))))" ;;   # L = barrera + 4.5 s: despues de soltarlo con margen
        C5) CREACION="DATEADD(hour, -9, SYSUTCDATETIME())" ;;                            # plazo vencido hace una hora
        *) CREACION="DATEADD(hour, -1, SYSUTCDATETIME())" ;;                             # plazo dentro de 7 horas
    esac

    # Preparacion: doctor, consultorio, paciente con cuenta y una cita pendiente de pago dentro de 10 dias xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @run int = ${RUN};
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PGC-' + CAST(@run AS varchar(4)) + '-%')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @room smallint, @doc int, @cta int, @pac int, @cita int, @lc int;
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('G' + CAST(@run AS varchar(4)) + '1', N'Consultorio concurrencia pagos');
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PGC-' + CAST(@run AS varchar(4)) + '-1', N'Prueba', N'${PREF}D', 'PRUG' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @doc = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador)
VALUES (@doc, 'PGC' + CAST(@run AS varchar(4)) + '1', @esp, @esp);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pc' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@cta, N'Prueba', N'${PREF}P', '1990-01-01', 'PRUC' + CAST(@run AS char(4)) + '01HABCDEA0');
SET @pac = SCOPE_IDENTITY();
DECLARE @ini datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 10, SYSUTCDATETIME()) AS date) AS datetime2(3)));
DECLARE @creacion datetime2(3) = ${CREACION};
DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp);
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                      fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @doc, @esp, @room,
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
        1, @ini, DATEADD(minute, 120, @ini), @precio, DATEADD(hour, 8, @creacion), @cta, @creacion);
SET @cita = SCOPE_IDENTITY();
INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
VALUES (@cita, '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19), @precio, @creacion, DATEADD(hour, 8, @creacion), 'issued');
SQL
    if [ $? -ne 0 ]; then
        echo "FALLA $esc: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi

    KEY_A="$(nuevo_guid)"
    if [ "$esc" = "C2" ]; then KEY_B="$KEY_A"; else KEY_B="$(nuevo_guid)"; fi

    # Sesion de pago: el paciente paga con su cuenta; imprime su resultado como "R <outcome> <replayed>" xd
    pagar() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @p int = (SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}P');
DECLARE @a int = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @p);
DECLARE @f varchar(20) = (SELECT c.folio FROM dbo.cita AS c WHERE c.id_paciente = @p);
CREATE TABLE #r (folio varchar(20), outcome varchar(12), appointmentStatus nvarchar(100), paymentState varchar(12), amount decimal(12,2), paidAt datetime2(3),
                 transactionId varchar(60), refundAmount decimal(12,2), refundState varchar(12), replayed bit);
IF CAST(GETDATE() AS time(3)) < CAST('${BAR_LOCAL}' AS time(3)) WAITFOR TIME '${BAR_LOCAL}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
WAITFOR DELAY '00:00:00.${2:-000}';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
INSERT INTO #r EXEC dbo.usp_pagar_cita_simulado @folio = @f, @id_paciente = @p, @id_cuenta_actor = @a, @clave_idempotencia = '$1';
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SELECT 'R ' + outcome + ' ' + CAST(replayed AS varchar(1)) FROM #r;
SQL
    }
    # Sesion de barrido: un EXEC simple; no se lee su resultado xd
    barrer() {
        sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BAR_LOCAL}' AS time(3)) WAITFOR TIME '${BAR_LOCAL}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_ejecutar_barridos @retraso_reembolso_minutos = 5;
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
    }
    # Sesion de cancelacion del paciente con su cuenta xd
    cancelar() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @p int = (SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}P');
DECLARE @a int = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @p);
DECLARE @f varchar(20) = (SELECT c.folio FROM dbo.cita AS c WHERE c.id_paciente = @p);
IF CAST(GETDATE() AS time(3)) < CAST('${BAR_LOCAL}' AS time(3)) WAITFOR TIME '${BAR_LOCAL}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
WAITFOR DELAY '00:00:00.${1:-000}';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_cancelar_cita_con_referencia @folio = @f, @id_paciente = @p, @id_cuenta_actor = @a, @fecha_referencia = NULL;
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
    }
    # Tercera sesion: toma el candado agenda_citas en la barrera y lo suelta 1.5 s despues. Las dos sesiones arrancan 0.3 s despues de la barrera y quedan
    # esperando el mismo candado, asi que las dos estan dentro del procedimiento cuando se libera: la ronda siempre prueba la carrera, sin depender de que el
    # sistema operativo arranque los dos procesos a la vez. xd
    retener() {
        sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BAR_LOCAL}' AS time(3)) WAITFOR TIME '${BAR_LOCAL}';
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
    case "$esc" in
        C1|C2)       ( pagar "$KEY_A" > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
                     ( pagar "$KEY_B" > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) & ;;
        C3a|C3b|C3c) ( pagar "$KEY_A" > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
                     ( barrer > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) & ;;
        # C4a: la cancelacion llega 150 ms despues del pago (gana el pago); C4b: el pago llega 150 ms despues (gana la cancelacion); C4c: sin retraso xd
        C4a)         ( pagar "$KEY_A" 000 > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
                     ( cancelar 150 > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) & ;;
        C4b)         ( pagar "$KEY_A" 150 > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
                     ( cancelar 000 > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) & ;;
        C4c)         ( pagar "$KEY_A" 000 > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
                     ( cancelar 000 > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) & ;;
        C5)          ( barrer > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
                     ( barrer > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) & ;;
    esac
    wait

    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then
        echo "FALLA $esc: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    RA=$(cat "$TMP/a.rc"); RB=$(cat "$TMP/b.rc")
    A0=$(marca "$TMP/a.out" T0); B0=$(marca "$TMP/b.out" T0); H0=$(marca "$TMP/h.out" H0); H1=$(marca "$TMP/h.out" H1)
    [ -n "$A0" ] && [ -n "$B0" ] || { echo "FALLA $esc: faltan las marcas de tiempo de arranque"; FALLAS=$((FALLAS + 1)); continue; }
    if [ "$(cat "$TMP/h.rc")" -ne 0 ] || [ -z "$H0" ] || [ -z "$H1" ]; then
        echo "FALLA $esc: la sesion que retiene el candado fallo"; sed 's/^/  H: /' "$TMP/h.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA $esc: interbloqueo (1205)"; FALLAS=$((FALLAS + 1)); continue
    fi
    if [ "$RA" -ne 0 ] || [ "$RB" -ne 0 ]; then
        echo "FALLA $esc: las dos sesiones debian terminar con exito (A=$RA B=$RB)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    # Las dos sesiones deben arrancar con el candado ya tomado y antes de soltarlo; asi las dos esperaron el mismo candado xd
    if ! awk -v h0="$H0" -v h1="$H1" -v a0="$A0" -v b0="$B0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        echo "FALLA $esc: las sesiones no esperaron juntas el candado (H0=$H0 A0=$A0 B0=$B0 H1=$H1), la ronda no probo concurrencia"; FALLAS=$((FALLAS + 1)); continue
    fi

    # Estado final de la cita: estado, linea, eventos del modulo por resultado, pagos, reembolsos por origen y filas de bitacora por transicion xd
    ESTADO=$(sql -h -1 -W -Q "SET NOCOUNT ON; DECLARE @c int = (SELECT c.id_cita FROM dbo.cita c JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P');
SELECT CAST((SELECT id_estado_cita FROM dbo.cita WHERE id_cita = @c) AS varchar(3))
 + ' ' + (SELECT estado FROM dbo.linea_captura WHERE id_cita = @c)
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.evento_proveedor_pago e JOIN dbo.linea_captura l ON l.id_linea_captura = e.id_linea_captura WHERE l.id_cita = @c AND e.resultado_coincidencia = 'matched') AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.evento_proveedor_pago e JOIN dbo.linea_captura l ON l.id_linea_captura = e.id_linea_captura WHERE l.id_cita = @c AND e.resultado_coincidencia = 'late') AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.evento_proveedor_pago e JOIN dbo.linea_captura l ON l.id_linea_captura = e.id_linea_captura WHERE l.id_cita = @c AND e.resultado_coincidencia = 'duplicate') AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.pago_en_linea pg JOIN dbo.linea_captura l ON l.id_linea_captura = pg.id_linea_captura WHERE l.id_cita = @c) AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @c AND origen = 'unapplied_payment') AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.solicitud_reembolso WHERE id_cita = @c AND origen = 'patient_cancellation') AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 2) AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_anterior = 1 AND id_estado_cita_nuevo = 3) AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_estado_cita WHERE id_cita = @c AND id_estado_cita_nuevo = 4) AS varchar(3))
 + ' ' + CAST((SELECT COUNT(*) FROM dbo.evento_proveedor_pago WHERE clave_deduplicacion = 'SIM-EVT-' + (SELECT RTRIM(codigo_referencia) FROM dbo.linea_captura WHERE id_cita = @c) + '-${KEY_A}') AS varchar(3))" | head -1 | tr -d '\r')
    # Campos: 1 estado de la cita, 2 linea, 3 matched, 4 late, 5 duplicate, 6 pagos, 7 reembolsos unapplied, 8 reembolsos patient_cancellation,
    # 9 filas 1->2, 10 filas 1->3, 11 filas ->4, 12 eventos con la llave A xd
    set -- $ESTADO
    E_CITA=$1; E_LIN=$2; N_M=$3; N_L=$4; N_D=$5; N_P=$6; N_RU=$7; N_RC=$8; B12=$9; B13=${10}; B4=${11}; N_KA=${12}
    RESA=$(grep '^R ' "$TMP/a.out" | head -1 | sed 's/[[:space:]]*$//'); RESB=$(grep '^R ' "$TMP/b.out" | head -1 | sed 's/[[:space:]]*$//')
    DET="cita=$E_CITA linea=$E_LIN matched=$N_M late=$N_L duplicate=$N_D pagos=$N_P reemb_tardio=$N_RU reemb_cancel=$N_RC b12=$B12 b13=$B13 b4=$B4 | A=[$RESA] B=[$RESB]"

    ok=0; GANA=""
    case "$esc" in
        C1)
            # Una sola gana y la otra es duplicate; un pago, una fila 1->2 xd
            if { [ "$RESA" = "R matched 0" ] && [ "$RESB" = "R duplicate 0" ]; } || { [ "$RESA" = "R duplicate 0" ] && [ "$RESB" = "R matched 0" ]; }; then
                [ "$E_CITA" = "2" ] && [ "$E_LIN" = "paid" ] && [ "$N_M" = "1" ] && [ "$N_D" = "1" ] && [ "$N_P" = "1" ] && [ "$B12" = "1" ] && [ "$N_RU" = "0" ] && ok=1
            fi ;;
        C2)
            # La misma llave: las dos con el mismo resultado, una reproduccion y un solo evento con esa llave xd
            if { [ "$RESA" = "R matched 0" ] && [ "$RESB" = "R matched 1" ]; } || { [ "$RESA" = "R matched 1" ] && [ "$RESB" = "R matched 0" ]; }; then
                [ "$E_CITA" = "2" ] && [ "$E_LIN" = "paid" ] && [ "$N_M" = "1" ] && [ "$N_D" = "0" ] && [ "$N_P" = "1" ] && [ "$B12" = "1" ] && [ "$N_KA" = "1" ] && ok=1
            fi ;;
        C3a|C3b|C3c)
            # Exactamente uno de dos estados finales coherentes; nunca la cita en 2 con la linea vencida ni la linea pagada con la cita en 3 xd
            if [ "$E_CITA" = "2" ] && [ "$E_LIN" = "paid" ] && [ "$N_M" = "1" ] && [ "$N_L" = "0" ] && [ "$N_P" = "1" ] && [ "$N_RU" = "0" ] && [ "$B12" = "1" ] && [ "$B13" = "0" ] && [ "$RESA" = "R matched 0" ]; then
                ok=1; GANA="pago a tiempo"
            elif [ "$E_CITA" = "3" ] && [ "$E_LIN" = "expired" ] && [ "$N_M" = "0" ] && [ "$N_L" = "1" ] && [ "$N_P" = "1" ] && [ "$N_RU" = "1" ] && [ "$B12" = "0" ] && [ "$B13" = "1" ] && [ "$RESA" = "R late 0" ]; then
                ok=1; GANA="vencimiento primero (pago tardio y reembolso)"
            fi
            # Las rondas con el plazo antes de soltar el candado (C3a) y con margen despues (C3c) tienen un solo final posible xd
            [ "$esc" = "C3a" ] && [ "$GANA" != "vencimiento primero (pago tardio y reembolso)" ] && ok=0
            [ "$esc" = "C3c" ] && [ "$GANA" != "pago a tiempo" ] && ok=0 ;;
        C4a|C4b|C4c)
            # Si gana el pago: cita en 4, linea paid y reembolso de la cancelacion; si gana la cancelacion: cita en 4, linea canceled y pago tardio con su reembolso xd
            if [ "$E_CITA" = "4" ] && [ "$B4" = "1" ] && [ "$N_P" = "1" ]; then
                if [ "$E_LIN" = "paid" ] && [ "$N_M" = "1" ] && [ "$N_RC" = "1" ] && [ "$N_RU" = "0" ] && [ "$RESA" = "R matched 0" ]; then ok=1; GANA="pago primero"; fi
                if [ "$E_LIN" = "canceled" ] && [ "$N_L" = "1" ] && [ "$N_RU" = "1" ] && [ "$N_RC" = "0" ] && [ "$RESA" = "R late 0" ]; then ok=1; GANA="cancelacion primero"; fi
            fi
            [ "$esc" = "C4a" ] && [ "$GANA" != "pago primero" ] && ok=0
            [ "$esc" = "C4b" ] && [ "$GANA" != "cancelacion primero" ] && ok=0 ;;
        C5)
            # Un solo vencimiento por cita xd
            [ "$E_CITA" = "3" ] && [ "$E_LIN" = "expired" ] && [ "$B13" = "1" ] && [ "$N_P" = "0" ] && ok=1 ;;
    esac
    if [ "$ok" -eq 1 ]; then
        echo "OK  $esc: ${GANA:-estado final coherente} ($DET)"
    else
        echo "FALLA $esc: estado final no esperado ($DET)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    fi
    GANA=""
done

# TC-03 (d): con el candado de la agenda ocupado mas alla de la espera, el pago da 51010 sin escribir nada xd
TOTAL=$((TOTAL + 1))
RUN=$(( (RANDOM % 9000) + 1000 ))
PREF="PruebaPagoC${RUN}"
sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @run int = ${RUN};
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PGC-' + CAST(@run AS varchar(4)) + '-%')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @room smallint, @doc int, @cta int, @pac int, @cita int;
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('G' + CAST(@run AS varchar(4)) + '1', N'Consultorio concurrencia pagos');
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PGC-' + CAST(@run AS varchar(4)) + '-1', N'Prueba', N'${PREF}D', 'PRUG' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @doc = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador) VALUES (@doc, 'PGC' + CAST(@run AS varchar(4)) + '1', @esp, @esp);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), 'pc' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (@cta, N'Prueba', N'${PREF}P', '1990-01-01', 'PRUC' + CAST(@run AS char(4)) + '01HABCDEA0');
SET @pac = SCOPE_IDENTITY();
DECLARE @ini datetime2(3) = DATEADD(hour, 16, CAST(CAST(DATEADD(day, 10, SYSUTCDATETIME()) AS date) AS datetime2(3)));
DECLARE @creacion datetime2(3) = DATEADD(hour, -1, SYSUTCDATETIME());
DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp);
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                      fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @doc, @esp, @room,
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
        1, @ini, DATEADD(minute, 120, @ini), @precio, DATEADD(hour, 8, @creacion), @cta, @creacion);
SET @cita = SCOPE_IDENTITY();
INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
VALUES (@cita, '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19), @precio, @creacion, DATEADD(hour, 8, @creacion), 'issued');
SQL
if [ $? -ne 0 ]; then
    echo "FALLA TC-03 (d): la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1))
else
    BARRERA=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r')
    # La sesion que retiene el candado lo toma en la barrera y lo mantiene 8 s, mas que la espera de 5 s del pago xd
    ( sql > "$TMP/h.out" 2>&1 <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
BEGIN TRANSACTION;
DECLARE @rc int;
EXEC @rc = sys.sp_getapplock @Resource = 'agenda_citas', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
IF @rc < 0 THROW 50002, N'No se obtuvo el candado de la agenda', 1;
PRINT 'H0 listo';
WAITFOR DELAY '00:00:08';
COMMIT TRANSACTION;
SQL
    ) &
    ( sql > "$TMP/a.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @p int = (SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}P');
DECLARE @a int = (SELECT id_cuenta_usuario FROM dbo.paciente WHERE id_paciente = @p);
DECLARE @f varchar(20) = (SELECT c.folio FROM dbo.cita AS c WHERE c.id_paciente = @p);
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
WAITFOR DELAY '00:00:00.500';
DECLARE @k uniqueidentifier = NEWID();
EXEC dbo.usp_pagar_cita_simulado @folio = @f, @id_paciente = @p, @id_cuenta_actor = @a, @clave_idempotencia = @k;
SQL
    ) &
    wait
    N_EV=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.evento_proveedor_pago e JOIN dbo.linea_captura l ON l.id_linea_captura = e.id_linea_captura JOIN dbo.cita c ON c.id_cita = l.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P'" | head -1 | tr -d '\r')
    ESTADO=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT c.id_estado_cita FROM dbo.cita c JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P'" | head -1 | tr -d '\r')
    if grep -q "Msg 51010," "$TMP/a.out" && [ "$N_EV" = "0" ] && [ "$ESTADO" = "1" ]; then
        echo "OK  TC-03 (d): con el candado ocupado el pago da 51010 y no escribe nada"
    else
        echo "FALLA TC-03 (d): se esperaba 51010 sin eventos y con la cita en 1 (eventos=$N_EV estado=$ESTADO)"; sed 's/^/  A: /' "$TMP/a.out"; FALLAS=$((FALLAS + 1))
    fi
fi

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas en $TOTAL rondas"
    exit 1
fi
echo "TOTAL $TOTAL rondas OK, 0 FALLA"
