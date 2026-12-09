#!/usr/bin/env bash
# Pruebas de concurrencia del bloque 5 (042_recepcion_pacientes_registro_bajas.sql; D-125, D-126; orden de candados de 042): xd
#   C1: la baja de un paciente contra una reserva suya (ambas toman agenda_citas y cita_paciente_<id>): gana una sola; si gana la baja la reserva recibe 51007 y si gana
#       la reserva la baja recibe 51340; nunca queda un paciente inactivo con una cita pendiente.
#   C2: la baja de un tecnico contra su registro de llegada a un servicio (ambas toman agenda_citas): gana una sola; si gana la llegada la baja recibe 51342 y si gana la
#       baja la llegada recibe 51172; nunca queda un tecnico inactivo atendiendo un servicio con llegada registrada.
#   C3: la baja de un paciente tutor contra el vinculo de un menor desde el portal (034, redefinido en 042; ambas toman cita_paciente_<id del tutor>): si gana la baja el
#       vinculo recibe 51082 y si gana el vinculo la baja recibe 51341; nunca queda un tutor inactivo con un menor vinculado.
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_recepcion.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. Una tercera sesion retiene el candado 1.5 s y las dos
# sesiones bajo prueba arrancan mientras lo retiene; si una llega tarde o no esperaron juntas, la ronda falla porque no probo concurrencia. Deja sus filas en la copia (prefijo
# PruebaRec); las bitacoras son de solo insercion y no se desactivan disparadores ni se borran filas xd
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
trap 'case "$TMP" in /?*/?*) rm -f "$TMP"/*; rmdir "$TMP" 2>/dev/null ;; esac' EXIT
RONDAS="${RONDAS_RECEPCION:-3}"
case "$RONDAS" in ''|*[!0-9]*) echo "FALLA: RONDAS_RECEPCION debe ser un entero"; exit 2 ;; esac
FALLAS=0
TOTAL=0

# La barrera es una fecha y hora completas (no solo la hora del dia) y cada sesion espera con un WAITFOR DELAY calculado, asi que una ronda que cruza la medianoche no se rompe xd
barrera() { sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(23), DATEADD(second, 5, GETDATE()), 121)" | head -1 | tr -d '\r'; }
# Las marcas son microsegundos desde 1970 en UTC (DATEDIFF_BIG), comparables aunque la ronda cruce la medianoche UTC o local xd
marca() { grep "^$2 " "$1" | head -1 | awk '{printf "%.0f", $2}'; }
MARCA_SQL="CAST(DATEDIFF_BIG(microsecond, '1970-01-01', SYSUTCDATETIME()) AS varchar(30))"
leer_rc() { local v; v="$(cat "$1" 2>/dev/null | tr -d '[:space:]')"; case "$v" in ''|*[!0-9]*) echo X ;; *) echo "$v" ;; esac; }
espera_sql() { echo "DECLARE @bar_ms int = DATEDIFF(millisecond, GETDATE(), CONVERT(datetime, '${BARRERA}', 121)); IF @bar_ms > 0 BEGIN DECLARE @bar_w char(12) = CONVERT(char(12), DATEADD(millisecond, @bar_ms, CAST('00:00:00' AS datetime)), 114); WAITFOR DELAY @bar_w; END ELSE PRINT 'BARRERA PERDIDA';"; }

# Una ronda: <nombre> <recurso del candado retenido> <cuerpo A> <cuerpo B> xd
correr() {
    local recurso="$2"
    rm -f "$TMP"/a.* "$TMP"/b.* "$TMP"/h.*
    BARRERA=$(barrera)
    ( sql > "$TMP/h.out" 2>&1 <<SQL
SET NOCOUNT ON;
$(espera_sql)
BEGIN TRANSACTION;
DECLARE @rc int;
EXEC @rc = sys.sp_getapplock @Resource = N'${recurso}', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
PRINT 'H0 ' + ${MARCA_SQL};
WAITFOR DELAY '00:00:01.500';
PRINT 'H1 ' + ${MARCA_SQL};
COMMIT TRANSACTION;
SQL
      echo $? > "$TMP/h.rc" ) &
    ( sql > "$TMP/a.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + ${MARCA_SQL};
$3
PRINT 'T1 ' + ${MARCA_SQL};
SQL
      echo $? > "$TMP/a.rc" ) &
    ( sql > "$TMP/b.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + ${MARCA_SQL};
$4
PRINT 'T1 ' + ${MARCA_SQL};
SQL
      echo $? > "$TMP/b.rc" ) &
    wait
}

# Juicio de una ronda: <nombre> <ronda> x x <error del perdedor si gana B> <error del perdedor si gana A>; deja PROBLEMA vacio si todo cuadra xd
juzgar() {
    PROBLEMA=""
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then PROBLEMA="una sesion llego tarde a la barrera"; return; fi
    if grep -q "Sqlcmd: Error:" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then PROBLEMA="una sesion no pudo conectarse"; return; fi
    if grep -qE "^Msg 1205," "$TMP/a.out" "$TMP/b.out"; then PROBLEMA="interbloqueo (1205)"; return; fi
    for f in a b h; do [ "$(leer_rc "$TMP/$f.rc")" = "X" ] && { PROBLEMA="falta el codigo de salida de la sesion $f"; return; }; done
    local H0 H1 A0 B0
    H0=$(marca "$TMP/h.out" H0); H1=$(marca "$TMP/h.out" H1); A0=$(marca "$TMP/a.out" T0); B0=$(marca "$TMP/b.out" T0)
    if [ -z "$H0" ] || [ -z "$H1" ] || [ -z "$A0" ] || [ -z "$B0" ]; then PROBLEMA="faltan marcas de tiempo"; return; fi
    if ! awk -v h0="$H0" -v h1="$H1" -v a0="$A0" -v b0="$B0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        PROBLEMA="las sesiones no esperaron juntas el candado (H0=$H0 A0=$A0 B0=$B0 H1=$H1)"; return
    fi
    local ra rb oka okb W1
    ra=$(leer_rc "$TMP/a.rc"); rb=$(leer_rc "$TMP/b.rc")
    oka=0; okb=0
    [ "$ra" = "0" ] && grep -q "^T1 " "$TMP/a.out" && ! grep -qE "^Msg [0-9]+," "$TMP/a.out" && oka=1
    [ "$rb" = "0" ] && grep -q "^T1 " "$TMP/b.out" && ! grep -qE "^Msg [0-9]+," "$TMP/b.out" && okb=1
    if [ $((oka + okb)) -ne 1 ]; then PROBLEMA="debia ganar exactamente una sesion (A=$oka B=$okb)"; return; fi
    # El ganador debe haber esperado el candado retenido: su T1 llega despues de que la sesion H lo suelta (H1); sin esto una ronda pasaria aunque el candado no se tomara xd
    if [ "$oka" = "1" ]; then W1=$(marca "$TMP/a.out" T1); else W1=$(marca "$TMP/b.out" T1); fi
    if [ -z "$W1" ] || ! awk -v w1="$W1" -v h1="$H1" 'BEGIN { exit !(w1 > h1) }'; then
        PROBLEMA="el ganador termino antes de que se soltara el candado retenido (T1=$W1 H1=$H1): no espero el candado"; return
    fi
    # Si gana A (la baja) pierde B con el error de $6; si gana B pierde A con el error de $5 xd
    local perdedor="a" esperados="$5"
    [ "$oka" = "1" ] && { perdedor="b"; esperados="$6"; }
    if ! grep -qE "^Msg ($esperados)," "$TMP/$perdedor.out" || grep -E "^Msg [0-9]+," "$TMP/$perdedor.out" | grep -qvE "^Msg ($esperados),"; then
        PROBLEMA="la sesion que perdio ($perdedor) no recibio solo uno de los errores ($esperados)"; return
    fi
}

# Consulta escalar sobre la copia de prueba xd
escalar() { sql -h -1 -W -Q "SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON; $1" | head -1 | tr -d '\r '; }

# Redibuja la corrida hasta que ninguno de sus datos exista ya en la copia (las filas se conservan a proposito) xd
corrida_libre() {
    local n
    for _ in $(seq 1 30); do
        RUN=$(( (RANDOM % 9000) + 1000 ))
        n=$(escalar "SELECT (SELECT COUNT(*) FROM dbo.empleado WHERE numero_empleado LIKE 'PRR-${RUN}-%' OR curp LIKE 'PRUR${RUN}%') + (SELECT COUNT(*) FROM dbo.paciente WHERE curp LIKE 'PRUR${RUN}%') + (SELECT COUNT(*) FROM dbo.consultorio WHERE codigo = 'R${RUN}1') + (SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE correo_acceso LIKE '%${RUN}@prueba.local')")
        [ "$n" = "0" ] && return 0
    done
    return 1
}

for ronda in $(seq 1 "$RONDAS"); do
    if ! corrida_libre; then echo "FALLA ronda $ronda: no se hallo un numero de corrida libre"; FALLAS=$((FALLAS + 1)); TOTAL=$((TOTAL + 3)); continue; fi
    PREF="PruebaRec${RUN}"
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON; SET XACT_ABORT ON;
DECLARE @run int = ${RUN}, @r varchar(4) = '${RUN}';
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRR-' + @r + '-%') THROW 50001, N'La corrida ya existe', 1;
BEGIN TRANSACTION;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @rec int, @cons smallint, @d int, @pP int, @cP int, @pG int, @cG int, @tec int, @cli int, @res int, @sv smallint, @rsv int;
-- Recepcionista con sesion xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), 'recr' + @r + '@prueba.local', 'x');
SET @rec = SCOPE_IDENTITY();
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad, fecha_vencimiento, ip_cliente)
VALUES (@rec, HASHBYTES('SHA2_256', N'rr${RUN}-REC'), SYSUTCDATETIME(), SYSUTCDATETIME(), NULL, '10.0.0.7');
-- Doctor con bloques todos los dias (para C1) xd
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('R' + @r + '1', N'Consultorio recepcion concurrencia');
SET @cons = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion) VALUES ('PRR-' + @r + '-1', N'Prueba', N'${PREF}D1', 'PRUR' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @d = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador) VALUES (@d, 'PRR' + @r + '1', @esp, @esp);
INSERT INTO dbo.bloque_horario (id_doctor, id_turno, dia_semana, hora_inicio, hora_fin, id_consultorio, fecha_vigencia_inicio, id_cuenta_creacion)
SELECT @d, t.id_turno, d.n, t.hora_inicio, t.hora_fin, @cons, '2026-01-01', @rec FROM (VALUES (1), (2), (3), (4), (5), (6), (7)) AS d(n) CROSS JOIN dbo.turno AS t WHERE t.codigo IN ('morning', 'afternoon');
-- C1: paciente con cuenta y sin citas xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'rp' + @r + '@prueba.local', 'x');
SET @cP = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (@cP, N'Prueba', N'${PREF}P', '1990-01-01', 'PRUR' + CAST(@run AS char(4)) + '02HABCDEA0');
-- C3: paciente tutor con cuenta y sin menores xd
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'rg' + @r + '@prueba.local', 'x');
SET @cG = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp) VALUES (@cG, N'Prueba', N'${PREF}G', '1985-01-01', 'PRUR' + CAST(@run AS char(4)) + '03HABCDEA0');
-- C2: tecnico del Laboratorio de Servicios generales y un servicio por realizar de un cliente sin cuenta adulto, con inicio fijo el 2030-03-05 10:00 local xd
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion) VALUES ('PRR-' + @r + '-2', N'Prueba', N'${PREF}T', 'PRUR' + CAST(@run AS char(4)) + '04HABCDEA0', '2020-01-01');
SET @tec = SCOPE_IDENTITY();
INSERT INTO dbo.tecnico (id_tecnico, id_especialidad) VALUES (@tec, NULL);
INSERT INTO dbo.cliente_sin_cuenta (nombre, apellido_paterno, genero, fecha_nacimiento, telefono, id_cuenta_registro) VALUES (N'Prueba', N'${PREF}C', 'male', '1980-01-01', '5555550199', @rec);
SET @cli = SCOPE_IDENTITY();
DECLARE @ini datetime2(3) = dbo.fn_utc_desde_local(CAST('2030-03-05T10:00:00' AS datetime2(3)));
DECLARE @n int = NEXT VALUE FOR dbo.seq_folio_reserva_servicio;
INSERT INTO dbo.reserva_servicio (folio, canal_reserva, id_cliente_sin_cuenta, id_cuenta_reserva, fecha_creacion) VALUES ('SRV-2030-' + RIGHT('000000' + CAST(@n AS varchar(6)), 6), 'cashier', @cli, @rec, DATEADD(day, -1, @ini));
SET @res = SCOPE_IDENTITY();
SELECT TOP (1) @sv = s.id_servicio FROM dbo.servicio AS s WHERE s.ambito = 'general' AND s.activo = 1 ORDER BY s.id_servicio;
INSERT INTO dbo.solicitud_servicio (id_servicio, nombre_servicio_congelado, id_reserva_servicio, cantidad, precio_unitario, fecha_inicio_programado, fecha_fin_programado, id_turno_programado,
                                    nombre_laboratorio_congelado, estado_cumplimiento, fecha_creacion)
SELECT s.id_servicio, s.nombre, @res, 1, s.precio, @ini, DATEADD(minute, 60, @ini), dbo.fn_turno_servicio(@ini), N'Laboratorio de Servicios generales', 'to_perform', DATEADD(day, -1, @ini)
FROM dbo.servicio AS s WHERE s.id_servicio = @sv;
COMMIT TRANSACTION;
SQL
    if [ $? -ne 0 ]; then echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); TOTAL=$((TOTAL + 3)); continue; fi
    TOK="HASHBYTES('SHA2_256', N'rr${RUN}-REC')"
    ID_P="(SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}P')"
    ID_G="(SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}G')"
    CTA_G="(SELECT id_cuenta_usuario FROM dbo.paciente WHERE apellido_paterno = N'${PREF}G')"
    TEC="(SELECT e.id_empleado FROM dbo.empleado AS e WHERE e.apellido_paterno = N'${PREF}T')"
    SOL="(SELECT TOP (1) ss.id_solicitud_servicio FROM dbo.solicitud_servicio AS ss JOIN dbo.reserva_servicio AS r ON r.id_reserva_servicio = ss.id_reserva_servicio JOIN dbo.cliente_sin_cuenta AS c ON c.id_cliente_sin_cuenta = r.id_cliente_sin_cuenta WHERE c.apellido_paterno = N'${PREF}C')"
    REC="(SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE correo_acceso = 'recr${RUN}@prueba.local')"

    # ---- C1: baja del paciente (A) contra su reserva (B); retiene agenda_citas xd
    TOTAL=$((TOTAL + 1))
    correr C1 agenda_citas \
"DECLARE @t binary(32) = ${TOK}, @p int = ${ID_P}; EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @t, @id_paciente = @p, @activar = 0, @motivo = N'Baja de prueba', @fecha_referencia = NULL;" \
"DECLARE @p int = ${ID_P}, @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE'), @d int = (SELECT e.id_empleado FROM dbo.empleado AS e WHERE e.apellido_paterno = N'${PREF}D1');
DECLARE @ini datetime2(3) = dbo.fn_utc_desde_local(DATEADD(hour, 10, CAST(DATEADD(day, 5, CAST(dbo.fn_hora_local(SYSUTCDATETIME()) AS date)) AS datetime2(3))));
EXEC dbo.usp_agendar_cita_con_referencia @p, @d, @esp, @ini, NULL, NULL;"
    # Si A gana, pierde B con 51007; si B gana, pierde A con 51340. juzgar toma el error del perdedor segun quien gano xd
    juzgar C1 "$ronda" x x "51340" "51007"
    if [ -z "$PROBLEMA" ]; then
        MAL=$(escalar "SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente AS p JOIN dbo.cita AS c ON c.id_paciente = p.id_paciente WHERE p.id_paciente = ${ID_P} AND p.activo = 0 AND c.id_estado_cita IN (1, 2)) THEN 1 ELSE 0 END")
        [ "$MAL" = "0" ] || PROBLEMA="quedo un paciente inactivo con una cita pendiente"
    fi
    if [ -n "$PROBLEMA" ]; then echo "FALLA ronda $ronda C1: $PROBLEMA"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1)); else echo "OK  ronda $ronda C1: la baja del paciente y su reserva se serializaron"; fi

    # ---- C2: baja del tecnico (A) contra la llegada al servicio (B); retiene agenda_citas xd
    TOTAL=$((TOTAL + 1))
    correr C2 agenda_citas \
"DECLARE @ref datetime2(3) = DATEADD(minute, -5, dbo.fn_utc_desde_local(CAST('2030-03-05T10:00:00' AS datetime2(3)))), @t binary(32) = ${TOK}, @tec int = ${TEC};
EXEC dbo.usp_cambiar_estado_tecnico_con_referencia @hash_token = @t, @id_tecnico = @tec, @activar = 0, @motivo = N'Baja de prueba', @fecha_referencia = @ref;" \
"DECLARE @ref datetime2(3) = DATEADD(minute, -5, dbo.fn_utc_desde_local(CAST('2030-03-05T10:00:00' AS datetime2(3)))), @sol int = ${SOL}, @tec int = ${TEC}, @rec int = ${REC};
EXEC dbo.usp_registrar_llegada_servicio_con_referencia @id_solicitud_servicio = @sol, @id_tecnico = @tec, @tipo_documento = 'ine', @id_cuenta_recepcion = @rec, @fecha_referencia = @ref;"
    juzgar C2 "$ronda" x x "51342" "51172"
    if [ -z "$PROBLEMA" ]; then
        MAL=$(escalar "SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.empleado AS e JOIN dbo.solicitud_servicio AS ss ON ss.id_tecnico_realiza = e.id_empleado WHERE e.id_empleado = ${TEC} AND e.activo = 0 AND ss.estado_cumplimiento = 'arrival_registered') THEN 1 ELSE 0 END")
        [ "$MAL" = "0" ] || PROBLEMA="quedo un tecnico inactivo con un servicio de llegada registrada"
    fi
    if [ -n "$PROBLEMA" ]; then echo "FALLA ronda $ronda C2: $PROBLEMA"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1)); else echo "OK  ronda $ronda C2: la baja del tecnico y la llegada se serializaron"; fi

    # ---- C3: baja del paciente tutor (A) contra el vinculo de un menor desde el portal (B); retiene cita_paciente_<id del tutor> xd
    TOTAL=$((TOTAL + 1))
    ID_G_NUM=$(escalar "SELECT ${ID_G}")
    correr C3 "cita_paciente_${ID_G_NUM}" \
"DECLARE @t binary(32) = ${TOK}, @g int = ${ID_G}; EXEC dbo.usp_cambiar_estado_paciente_con_referencia @hash_token = @t, @id_paciente = @g, @activar = 0, @motivo = N'Baja de prueba', @fecha_referencia = NULL;" \
"DECLARE @nac date = DATEADD(year, -5, CAST(SYSUTCDATETIME() AS date)), @cta int = ${CTA_G};
EXEC dbo.usp_vincular_menor_tutor_con_referencia @id_cuenta_actor = @cta, @curp = 'PRUR${RUN}05MABCDEA0', @nombre = N'Menor', @apellido_paterno = N'${PREF}M', @fecha_nacimiento = @nac, @genero = 'male', @parentesco = N'Padre';"
    juzgar C3 "$ronda" x x "51341" "51082"
    if [ -z "$PROBLEMA" ]; then
        MAL=$(escalar "SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.paciente AS p JOIN dbo.tutor AS t ON t.id_cuenta_usuario = p.id_cuenta_usuario JOIN dbo.paciente_tutor AS pt ON pt.id_tutor = t.id_tutor AND pt.activo = 1 WHERE p.id_paciente = ${ID_G} AND p.activo = 0) THEN 1 ELSE 0 END")
        [ "$MAL" = "0" ] || PROBLEMA="quedo un tutor inactivo con un menor vinculado (D-125)"
    fi
    if [ -n "$PROBLEMA" ]; then echo "FALLA ronda $ronda C3: $PROBLEMA"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1)); else echo "OK  ronda $ronda C3: la baja del tutor y el vinculo del portal se serializaron"; fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS de $TOTAL comprobaciones fallaron"; exit 1
fi
echo "TOTAL $TOTAL comprobaciones OK, 0 FALLA"
