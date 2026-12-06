#!/usr/bin/env bash
# Prueba de concurrencia de la compra de servicios en el hospital (021, D-94; diseno de D-94 seccion 5.2): tres escenarios en tres rondas. Una tercera
# sesion retiene el candado y las dos sesiones bajo prueba arrancan mientras lo retiene y antes de que lo suelte; si no, la ronda falla porque no probo
# concurrencia. Las sesiones llaman los procedimientos _con_referencia con un instante fijo (dia local 2030-03-04 y 2030-03-05): la regla de noche no
# depende de la hora de la corrida xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_compras_servicios.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. No desactiva disparadores ni
# borra filas; cada ronda usa un numero de corrida nuevo (prefijo PruebaCatC, que prueba_catalogos_admin tolera inactivo) y al final deja inactivos sus
# servicios y con la bandera encendida el de pago despues xd
# Escenarios: K1 dos cajeros cobran la misma compra Pendiente de cobro con fichas distintas (candado agenda_citas): un recibo y un 51123; K4 la revision
# del administrador contra el cobro de la misma incidencia pendiente (fila de la incidencia): el cobro siempre gana y la revision llega primero o da 51128;
# K5 la misma clave de registro dos veces (candado compra_servicio_clave_<clave>): una compra nueva y una repeticion idempotente; K8 (revision
# 2026-12-06) la compra en linea contra la desactivacion de la especialidad de su laboratorio (candado agenda_citas): gana una sola, nunca las dos xd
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
RONDAS=3
FALLAS=0

RE_RECIBO='^[0-9]+\|VTA-[0-9]{4}-[0-9]{6}\|'
RE_COMPRA='^SRV-[0-9]{4}-[0-9]{6}\|'
RE_INCIDENCIA='^[0-9]+\|SRV-[0-9]{4}-[0-9]{6}\|'
A_OK=''; A_RECH=''; B_OK=''; B_RECH=''

q() { sql -h -1 -W -Q "SET NOCOUNT ON; $1" 2>&1 | head -1 | tr -d '\r'; }

# Una venta por el procedimiento interno con un cajero, una ficha y un instante fijo xd
sesion_venta() {
    sql -W -s '|' -h -1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
DECLARE @c int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = '$1');
EXEC dbo.usp_cobrar_venta_con_referencia @id_cuenta_cajero = @c, @token_cobro = '$2', @id_paciente = $3, @lineas = N'$4', @total_esperado = $5, @fecha_referencia = '$6';
SQL
}

# El registro de una compra por recepcion (REC-00001) con un instante fijo xd
sesion_registro() {
    sql -W -s '|' -h -1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
DECLARE @c int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
EXEC dbo.usp_registrar_compra_servicios_con_referencia @id_cuenta_recepcion = @c, @clave_registro = '$1', @id_paciente = $2, @lineas = N'$3', @total_esperado = $4, @fecha_referencia = '2030-03-04T16:00:00';
SQL
}

# La revision del administrador (ADM-00001) con un instante fijo xd
sesion_revision() {
    sql -W -s '|' -h -1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
DECLARE @c int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'ADM-00001');
EXEC dbo.usp_revisar_incidencia_servicio_con_referencia @id_cuenta_administrador = @c, @id_incidencia = $1, @motivo_revision = N'Revision de prueba de concurrencia', @fecha_referencia = '2030-03-05T16:00:00';
SQL
}

# La compra en linea de un servicio de especialidad por el procedimiento interno, con un instante fijo y el total de la pantalla xd
sesion_compra_linea() {
    sql -W -s '|' -h -1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_comprar_servicios_en_linea_con_referencia @id_paciente = $1, @id_cuenta_actor = $2, @lineas = N'$3', @clave_idempotencia = '$4',
     @resultado_simulado = 'approved', @fecha_referencia = '2030-03-04T16:00:00', @total_esperado = 200.00;
SQL
}

# La desactivacion de una especialidad por el procedimiento interno, con un instante fijo xd
sesion_desactivar() {
    sql -W -s '|' -h -1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_cambiar_estado_especialidad_con_referencia @identificador_administrador = 'ADM-00001', @id_especialidad = $1, @activo = 0, @fecha_referencia = '2030-03-04T16:00:00';
PRINT 'OKDESACTIVA';
SQL
}

# Tercera sesion: toma un candado de aplicacion ($1) en la barrera y lo suelta 1.5 s despues xd
retener_candado() {
    sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
DECLARE @rc int;
EXEC @rc = sys.sp_getapplock @Resource = N'$1', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
IF @rc < 0 THROW 50002, N'No se obtuvo el candado', 1;
PRINT 'H0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
WAITFOR DELAY '00:00:01.500';
PRINT 'H1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
COMMIT TRANSACTION;
SQL
}

# Tercera sesion del escenario K4: toma la fila de la incidencia con UPDLOCK y HOLDLOCK xd
retener_incidencia() {
    sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
DECLARE @x varchar(12);
SELECT @x = i.estado FROM dbo.incidencia_servicio_sin_pagar AS i WITH (UPDLOCK, HOLDLOCK) WHERE i.id_incidencia_servicio_sin_pagar = $1;
PRINT 'H0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
WAITFOR DELAY '00:00:01.500';
PRINT 'H1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
COMMIT TRANSACTION;
SQL
}

marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }
con() { grep -qE "$2" "$1" && echo 1 || echo 0; }

lanzar() {
    BARRERA=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r')
    ( eval "$HOLDER_CMD" > "$TMP/h.out" 2>&1; echo $? > "$TMP/h.rc" ) &
    ( eval "$A_CMD" > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( eval "$B_CMD" > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait
}

# Exito: estado 0, la expresion de exito y ningun error. Rechazo: estado distinto de cero, el numero exacto y sin exito (mismo criterio que la caja) xd
estado_sesion() {
    local w=$1 ok_re=$2 rech=$3 rc
    if [ ! -f "$TMP/$w.rc" ]; then echo "la sesion $w no dejo archivo de estado"; return 1; fi
    rc=$(tr -d '[:space:]' < "$TMP/$w.rc")
    case "$rc" in ''|*[!0-9]*) echo "el estado de la sesion $w esta mal formado ($rc)"; return 1 ;; esac
    if grep -qE "$ok_re" "$TMP/$w.out"; then
        if [ -n "$rech" ]; then echo "la sesion $w tuvo exito y se esperaba el rechazo $rech"; return 1; fi
        if [ "$rc" -ne 0 ]; then echo "la sesion $w con exito salio con estado $rc"; return 1; fi
        if grep -qE "^(Msg [0-9]+,|Sqlcmd: Error)" "$TMP/$w.out"; then echo "la sesion $w con exito trae un error inesperado"; return 1; fi
    else
        if [ -z "$rech" ]; then echo "la sesion $w no tuvo exito y se esperaba que si"; return 1; fi
        if [ "$rc" -eq 0 ]; then echo "la sesion $w se rechazo con estado 0 (se esperaba distinto de cero)"; return 1; fi
        if ! grep -q "Msg $rech," "$TMP/$w.out"; then echo "la sesion $w no trae el error $rech"; return 1; fi
    fi
    return 0
}

comunes() {
    local ronda=$1 esc=$2
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then
        echo "FALLA ronda $ronda escenario $esc: una sesion llego tarde a la barrera"; return 1
    fi
    if grep -qE "Msg (1205|2627|2601)," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda escenario $esc: interbloqueo o llave repetida (1205, 2627 o 2601)"; return 1
    fi
    local a0 b0 h0 h1
    a0=$(marca "$TMP/a.out" T0); b0=$(marca "$TMP/b.out" T0); h0=$(marca "$TMP/h.out" H0); h1=$(marca "$TMP/h.out" H1)
    if [ -z "$a0" ] || [ -z "$b0" ]; then echo "FALLA ronda $ronda escenario $esc: faltan las marcas de tiempo de arranque"; return 1; fi
    if [ "$(cat "$TMP/h.rc")" -ne 0 ] || [ -z "$h0" ] || [ -z "$h1" ]; then
        echo "FALLA ronda $ronda escenario $esc: la sesion que retiene el candado fallo"; sed 's/^/  H: /' "$TMP/h.out"; return 1
    fi
    if ! awk -v h0="$h0" -v h1="$h1" -v a0="$a0" -v b0="$b0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        echo "FALLA ronda $ronda escenario $esc: las sesiones no arrancaron con el candado retenido (H0=$h0 A0=$a0 B0=$b0 H1=$h1)"; return 1
    fi
    local motivo
    if ! motivo=$(estado_sesion a "$A_OK" "$A_RECH"); then echo "FALLA ronda $ronda escenario $esc: $motivo"; return 1; fi
    if ! motivo=$(estado_sesion b "$B_OK" "$B_RECH"); then echo "FALLA ronda $ronda escenario $esc: $motivo"; return 1; fi
    return 0
}

volcar() { sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; }

for ronda in $(seq 1 "$RONDAS"); do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCatC${RUN}"
    HAY=$(q "SELECT COUNT(*) FROM dbo.servicio WHERE nombre LIKE N'${PREF}%'")
    if [ "$HAY" != "0" ]; then echo "FALLA ronda $ronda: la corrida $RUN ya existe"; FALLAS=$((FALLAS + 1)); continue; fi

    # Preparacion como dbo: dos servicios generales (S1 se paga antes, S0 despues), dos pacientes (P para K1 y K5; Q para K4, porque su incidencia pendiente
    # obliga a cobrarla en toda venta de dia de su comprador, PROVISIONAL sin ID 16), la compra de K1 (S1 Pendiente de cobro) y la de K4
    # (S0 realizado sin pagar con su incidencia del sistema, sembrada como la dejaria el barrido de servicios-a) xd
    sql > "$TMP/prep.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
DECLARE @rc int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-00001');
DECLARE @tec int = (SELECT TOP (1) t.id_tecnico FROM dbo.tecnico AS t JOIN dbo.empleado AS e ON e.id_empleado = t.id_tecnico WHERE e.activo = 1 ORDER BY t.id_tecnico);
INSERT INTO dbo.servicio (nombre, precio, ambito, reservable_en_linea, se_paga_antes, activo) VALUES (N'${PREF}S1', 150.00, 'general', 0, 1, 1), (N'${PREF}S0', 80.00, 'general', 0, 0, 1);
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (N'Prueba', N'${PREF}Q', '1990-01-01', 'PRCD${RUN}01HABCDEA0');
DECLARE @p4 int = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (N'Prueba', N'${PREF}P', '1990-01-01', 'PRCC${RUN}01HABCDEA0');
DECLARE @p int = SCOPE_IDENTITY(), @s1 int = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'${PREF}S1'), @s0 int = (SELECT id_servicio FROM dbo.servicio WHERE nombre = N'${PREF}S0');
DECLARE @l1 nvarchar(200) = N'[{"idServicio":' + CAST(@s1 AS nvarchar(10)) + N',"inicio":"2030-03-04T12:00:00-06:00"}]';
DECLARE @l0 nvarchar(200) = N'[{"idServicio":' + CAST(@s0 AS nvarchar(10)) + N',"inicio":"2030-03-04T12:00:00-06:00"}]';
EXEC dbo.usp_registrar_compra_servicios_con_referencia @id_cuenta_recepcion = @rc, @clave_registro = '${PREF}k1', @id_paciente = @p, @lineas = @l1, @total_esperado = 150.00, @fecha_referencia = '2030-03-04T16:00:00';
EXEC dbo.usp_registrar_compra_servicios_con_referencia @id_cuenta_recepcion = @rc, @clave_registro = '${PREF}k4', @id_paciente = @p4, @lineas = @l0, @total_esperado = 80.00, @fecha_referencia = '2030-03-04T16:00:00';
DECLARE @r4 int = (SELECT ss.id_solicitud_servicio FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio WHERE r.clave_registro = '${PREF}k4');
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'arrival_registered', id_tecnico_realiza = @tec, fecha_asignacion_tecnico = '2030-03-04T17:55:00', id_cuenta_asigna_tecnico = @rc WHERE id_solicitud_servicio = @r4;
UPDATE dbo.solicitud_servicio SET estado_cumplimiento = 'performed', fecha_desenlace = '2030-03-04T19:00:00' WHERE id_solicitud_servicio = @r4;
INSERT INTO dbo.incidencia_servicio_sin_pagar (id_solicitud_servicio, monto_adeudado, tipo_registra, fecha_registro, motivo) VALUES (@r4, 80.00, 'system', '2030-03-05T03:00:00', N'Servicio realizado sin pagar');
SQL
    if [ $? -ne 0 ]; then echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/prep.out" | grep -E "Msg|^  [A-Z]" | head -10; FALLAS=$((FALLAS + 1)); continue; fi
    P=$(q "SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}P'")
    P4=$(q "SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}Q'")
    S1=$(q "SELECT id_servicio FROM dbo.servicio WHERE nombre = N'${PREF}S1'")
    R1=$(q "SELECT ss.id_solicitud_servicio FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio WHERE r.clave_registro = '${PREF}k1'")
    R4=$(q "SELECT ss.id_solicitud_servicio FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio WHERE r.clave_registro = '${PREF}k4'")
    I4=$(q "SELECT id_incidencia_servicio_sin_pagar FROM dbo.incidencia_servicio_sin_pagar WHERE id_solicitud_servicio = $R4")
    TK="cs${RUN}"
    RONDA_OK=1

    # ---- K1: dos cajeros cobran la misma compra Pendiente de cobro con fichas distintas ---- xd
    HOLDER_CMD="retener_candado agenda_citas"
    A_CMD="sesion_venta CAJ-00001 ${TK}k1a $P '[{\"idSolicitudServicio\":$R1}]' 150.00 2030-03-04T17:00:00"
    B_CMD="sesion_venta CAJ-00002 ${TK}k1b $P '[{\"idSolicitudServicio\":$R1}]' 150.00 2030-03-04T17:00:00"
    A_OK=$RE_RECIBO; B_OK=$RE_RECIBO; A_RECH=51123; B_RECH=51123
    lanzar
    if grep -qE "$RE_RECIBO" "$TMP/a.out"; then A_RECH=''; else B_RECH=''; fi
    if ! comunes "$ronda" K1; then RONDA_OK=0; volcar
    else
        OKS=$(( $(con "$TMP/a.out" "$RE_RECIBO") + $(con "$TMP/b.out" "$RE_RECIBO") ))
        LINEAS=$(q "SELECT COUNT(*) FROM dbo.linea_venta WHERE id_solicitud_servicio = $R1")
        ESTADO=$(q "SELECT estado_cumplimiento FROM dbo.solicitud_servicio WHERE id_solicitud_servicio = $R1")
        PAGOS=$(q "SELECT COUNT(*) FROM dbo.bitacora_solicitud_servicio WHERE id_solicitud_servicio = $R1 AND aspecto = 'payment' AND valor_anterior = N'pending_collection'")
        if [ "$OKS" -ne 1 ] || [ "$LINEAS" != "1" ] || [ "$ESTADO" != "to_perform" ] || [ "$PAGOS" != "1" ]; then
            echo "FALLA ronda $ronda escenario K1: recibos=$OKS lineas=$LINEAS estado=$ESTADO transiciones=$PAGOS (se esperaba 1, 1, to_perform y 1)"; volcar; RONDA_OK=0
        fi
    fi

    # ---- K4: la revision del administrador contra el cobro de la misma incidencia pendiente ---- xd
    HOLDER_CMD="retener_incidencia $I4"
    A_CMD="sesion_venta CAJ-00001 ${TK}k4 $P4 '[{\"idSolicitudServicio\":$R4}]' 80.00 2030-03-05T16:00:00"
    B_CMD="sesion_revision $I4"
    A_OK=$RE_RECIBO; B_OK=$RE_INCIDENCIA; A_RECH=''; B_RECH=51128
    lanzar
    REV_OK=$(con "$TMP/b.out" "$RE_INCIDENCIA")
    [ "$REV_OK" = "1" ] && B_RECH=''
    if ! comunes "$ronda" K4; then RONDA_OK=0; volcar
    else
        EST=$(q "SELECT estado FROM dbo.incidencia_servicio_sin_pagar WHERE id_incidencia_servicio_sin_pagar = $I4")
        PAGA=$(q "SELECT CASE WHEN i.id_venta_pago = v.id_venta THEN 1 ELSE 0 END FROM dbo.incidencia_servicio_sin_pagar AS i JOIN dbo.venta AS v ON v.token_cobro = '${TK}k4' WHERE i.id_incidencia_servicio_sin_pagar = $I4")
        REVISOR=$(q "SELECT CASE WHEN id_cuenta_revisa IS NULL THEN 0 ELSE 1 END FROM dbo.incidencia_servicio_sin_pagar WHERE id_incidencia_servicio_sin_pagar = $I4")
        LINEAS=$(q "SELECT COUNT(*) FROM dbo.linea_venta WHERE id_solicitud_servicio = $R4")
        if [ "$EST" != "paid_later" ] || [ "$PAGA" != "1" ] || [ "$LINEAS" != "1" ] || [ "$REVISOR" != "$REV_OK" ]; then
            echo "FALLA ronda $ronda escenario K4: estado=$EST pagadaPorLaVenta=$PAGA lineas=$LINEAS revisor=$REVISOR revisionOK=$REV_OK (se esperaba paid_later, 1, 1 y el revisor solo si la revision gano)"; volcar; RONDA_OK=0
        fi
    fi

    # ---- K5: la misma clave de registro dos veces ---- xd
    HOLDER_CMD="retener_candado compra_servicio_clave_${PREF}k5"
    A_CMD="sesion_registro ${PREF}k5 $P '[{\"idServicio\":$S1,\"inicio\":\"2030-03-04T13:00:00-06:00\"}]' 150.00"
    B_CMD="sesion_registro ${PREF}k5 $P '[{\"idServicio\":$S1,\"inicio\":\"2030-03-04T13:00:00-06:00\"}]' 150.00"
    A_OK=$RE_COMPRA; B_OK=$RE_COMPRA; A_RECH=''; B_RECH=''
    lanzar
    if ! comunes "$ronda" K5; then RONDA_OK=0; volcar
    else
        YA=$(grep -hE "$RE_COMPRA" "$TMP/a.out" "$TMP/b.out" | awk -F'|' '{print $NF}' | sort | tr -d '\n')
        COMPRAS=$(q "SELECT COUNT(*) FROM dbo.reserva_servicio WHERE clave_registro = '${PREF}k5'")
        SOLS=$(q "SELECT COUNT(*) FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio WHERE r.clave_registro = '${PREF}k5'")
        if [ "$YA" != "01" ] || [ "$COMPRAS" != "1" ] || [ "$SOLS" != "1" ]; then
            echo "FALLA ronda $ronda escenario K5: alreadyRegistered=$YA compras=$COMPRAS solicitudes=$SOLS (se esperaba 01, 1 y 1)"; volcar; RONDA_OK=0
        fi
    fi

    # ---- K8: la compra en linea contra la desactivacion de la especialidad de su laboratorio ---- xd
    sql > "$TMP/prep8.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
DECLARE @codigo char(3) = CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + 'W';
WHILE EXISTS (SELECT 1 FROM dbo.especialidad WHERE codigo_institucional = @codigo)
    SET @codigo = CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + CHAR(65 + ABS(CHECKSUM(NEWID())) % 26) + 'W';
INSERT INTO dbo.especialidad (nombre, codigo_institucional, precio_consulta, activo) VALUES (N'${PREF}E', @codigo, 500.00, 1);
DECLARE @e int = SCOPE_IDENTITY(), @e2 int = (SELECT TOP (1) id_especialidad FROM dbo.especialidad WHERE activo = 1 AND nombre NOT LIKE N'Prueba%' ORDER BY id_especialidad);
INSERT INTO dbo.servicio (nombre, precio, ambito, reservable_en_linea, se_paga_antes, activo) VALUES (N'${PREF}SL', 200.00, 'specialty', 1, 1, 1);
DECLARE @s int = SCOPE_IDENTITY();
-- Dos ligas: la desactivacion no se rechaza por ser la unica liga del servicio (D-104), solo por la compra viva en su laboratorio xd
INSERT INTO dbo.especialidad_servicio (id_especialidad, id_servicio, activo) VALUES (@e, @s, 1), (@e2, @s, 1);
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'ccs${RUN}@prueba.local', 'x');
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (SCOPE_IDENTITY(), N'Prueba', N'${PREF}L', '1990-01-01', 'PRCL${RUN}01HABCDEA0');
SQL
    if [ $? -ne 0 ]; then echo "FALLA ronda $ronda: la preparacion de K8 fallo"; sed 's/^/  /' "$TMP/prep8.out" | head -10; RONDA_OK=0
    else
        E8=$(q "SELECT id_especialidad FROM dbo.especialidad WHERE nombre = N'${PREF}E'")
        S8=$(q "SELECT id_servicio FROM dbo.servicio WHERE nombre = N'${PREF}SL'")
        P8=$(q "SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}L'")
        C8=$(q "SELECT id_cuenta_usuario FROM dbo.paciente WHERE apellido_paterno = N'${PREF}L'")
        G8=$(q "SELECT LOWER(CONVERT(char(36), NEWID()))")
        HOLDER_CMD="retener_candado agenda_citas"
        A_CMD="sesion_compra_linea $P8 $C8 '[{\"idServicio\":$S8,\"idEspecialidad\":$E8,\"inicio\":\"2030-03-05T10:00:00-06:00\"}]' $G8"
        B_CMD="sesion_desactivar $E8"
        A_OK='^matched\|SRV-'; B_OK='^OKDESACTIVA'; A_RECH=51160; B_RECH=51044
        lanzar
        COMPRA=$(con "$TMP/a.out" "$A_OK"); DESACT=$(con "$TMP/b.out" "$B_OK")
        [ "$COMPRA" = "1" ] && A_RECH=''
        [ "$DESACT" = "1" ] && B_RECH=''
        if ! comunes "$ronda" K8; then RONDA_OK=0; volcar
        else
            ACTIVA=$(q "SELECT CAST(activo AS int) FROM dbo.especialidad WHERE id_especialidad = $E8")
            RESERVAS=$(q "SELECT COUNT(*) FROM dbo.solicitud_servicio WHERE id_servicio = $S8")
            if [ $((COMPRA + DESACT)) -ne 1 ] || { [ "$COMPRA" = "1" ] && { [ "$ACTIVA" != "1" ] || [ "$RESERVAS" != "1" ]; }; } || { [ "$DESACT" = "1" ] && { [ "$ACTIVA" != "0" ] || [ "$RESERVAS" != "0" ]; }; }; then
                echo "FALLA ronda $ronda escenario K8: compra=$COMPRA desactivacion=$DESACT activa=$ACTIVA solicitudes=$RESERVAS (se esperaba exactamente una de las dos y el estado que le corresponde)"; volcar; RONDA_OK=0
            fi
        fi
        q "UPDATE dbo.especialidad_servicio SET activo = 0 WHERE id_servicio = $S8; UPDATE dbo.especialidad SET activo = 0 WHERE id_especialidad = $E8; SELECT 1" > /dev/null
    fi

    # Limpieza de la corrida: servicios inactivos y la bandera encendida (prueba_catalogos_admin y la regla de D-111 de prueba_servicios) xd
    q "UPDATE dbo.servicio SET se_paga_antes = 1, activo = 0 WHERE nombre LIKE N'${PREF}S_'; SELECT 1" > /dev/null

    if [ "$RONDA_OK" -eq 1 ]; then
        echo "OK  ronda $ronda: K1 (dos cajeros, la misma compra), K4 (revision contra cobro), K5 (la misma clave de registro) y K8 (compra en linea contra desactivacion)"
    else
        FALLAS=$((FALLAS + 1))
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas en $RONDAS rondas"
    exit 1
fi
echo "TOTAL $RONDAS rondas OK, 0 FALLA"
