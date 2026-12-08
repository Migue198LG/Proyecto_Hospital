#!/usr/bin/env bash
# Pruebas de concurrencia de la identidad (SPEC-009 CA-17, CA-13; orden de candados del diseno de M1): xd
#   R1: dos cambios de contrasena con el mismo hash actual verificado: exactamente uno tiene exito, el otro recibe 51077 (PASSWORD_STALE); sin
#       revocar las otras sesiones. Una variante con la revocacion por omision: el que pierde recibe 51075 o 51077, nunca un segundo exito.
#   R2: la baja de una cuenta contra su inicio de sesion: al final la cuenta esta inactiva y NO queda ninguna sesion sin revocar; el inicio termina
#       con exito (y su sesion queda revocada) o con 51076.
#   R4: 20 validaciones de una sesion mientras otra sesion desactiva y reactiva la cuenta: sin interbloqueo; tras la desactivacion todas dan 51075.
#       Cada validacion atrapa su error y lo imprime como "V i n": un n = 1205 es un interbloqueo y cualquier otro n distinto de 0 y 51075 es un
#       numero inesperado; los dos son FALLA con su propio mensaje y se imprimen las lineas. xd
#   (R3, el registro con el mismo CURP o correo, no se prueba: el registro de pacientes no tiene dueno de modulo y no esta construido.)
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_identidad.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Cada sesion se juzga por su codigo de salida, su marca de exito y su salida: una que debia tener exito necesita codigo 0, su marca y ningun
# "Msg" ni "Sqlcmd: Error:"; una que debia ser rechazada necesita codigo distinto de cero, exactamente el numero de error esperado y ninguna marca
# de exito; un archivo de codigo ausente o mal formado hace fallar la ronda. La sesion que retiene el bloqueo imprime la hora del servidor al tomarlo
# y la ronda falla si no es anterior al arranque de las otras dos. xd
# Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta. Las bitacoras son de solo insercion:
# la prueba no desactiva disparadores ni borra filas; cada ronda usa un numero de corrida nuevo (prefijo PruebaCid). xd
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
# Tres rondas por omision; RONDAS_IDENTIDAD (1 a 50) permite repetirla con carga para buscar interbloqueos intermitentes xd
RONDAS="${RONDAS_IDENTIDAD:-3}"
case "$RONDAS" in ''|*[!0-9]*) echo "FALLA: RONDAS_IDENTIDAD debe ser un entero"; exit 2 ;; esac
if [ "$RONDAS" -lt 1 ] || [ "$RONDAS" -gt 50 ]; then echo "FALLA: RONDAS_IDENTIDAD debe estar entre 1 y 50"; exit 2; fi
FALLAS=0
HP='$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh'
HA='$argon2id$v=19$m=19456,t=2,p=1$bnVldmFB$bnVldmFBbnVldmFB'
HB='$argon2id$v=19$m=19456,t=2,p=1$bnVldmFC$bnVldmFCbnVldmFC'

# Hora del servidor mas 5 s, calculada una vez, para que todas las sesiones arranquen juntas xd
barrera() { sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r'; }
marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }
# Prefijo de cada sesion de SQL: espera a la barrera (BARRERA PERDIDA si llego tarde) xd
espera_sql() {
    echo "IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}'; ELSE PRINT 'BARRERA PERDIDA';"
}
# Sesion que retiene el bloqueo de la fila de la cuenta (el que esperan las otras dos) 1.5 s y lo suelta xd
retener_cuenta() {
    sql <<SQL
SET NOCOUNT ON;
$(espera_sql)
BEGIN TRANSACTION;
DECLARE @x int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WITH (UPDLOCK, HOLDLOCK) WHERE id_cuenta_usuario = ${1});
PRINT 'H0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
WAITFOR DELAY '00:00:01.500';
PRINT 'H1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
COMMIT TRANSACTION;
PRINT 'HC ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
}
# Corre la sesion que retiene y las dos que compiten (cuerpos en las variables CUERPO_A y CUERPO_B) xd
correr_dos() {
    # Sin restos de la ronda anterior: un archivo de codigo que falte debe hacer fallar la ronda, no leerse de la anterior xd
    rm -f "$TMP/a.out" "$TMP/b.out" "$TMP/h.out" "$TMP/a.rc" "$TMP/b.rc" "$TMP/h.rc"
    BARRERA=$(barrera)
    ( retener_cuenta "$1" > "$TMP/h.out" 2>&1; echo $? > "$TMP/h.rc" ) &
    ( sql > "$TMP/a.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
${CUERPO_A}
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
      echo $? > "$TMP/a.rc" ) &
    ( sql > "$TMP/b.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
${CUERPO_B}
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
      echo $? > "$TMP/b.rc" ) &
    wait
}
# Comprobaciones comunes de las rondas con retencion: nadie llego tarde y las dos esperaron juntas el mismo bloqueo; deja en $PROBLEMA el motivo xd
verificar_espera() {
    PROBLEMA=""
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then PROBLEMA="una sesion llego tarde a la barrera"; return; fi
    if grep -q "Sqlcmd: Error:" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then PROBLEMA="una sesion no pudo conectarse (Sqlcmd: Error:)"; return; fi
    if grep -qE "^Msg 1205," "$TMP/a.out" "$TMP/b.out"; then PROBLEMA="interbloqueo (1205)"; return; fi
    if grep -qE "^Msg (2601|2627)," "$TMP/a.out" "$TMP/b.out"; then PROBLEMA="llave duplicada (2601 o 2627)"; return; fi
    for f in a b h; do
        if [ "$(leer_rc "$TMP/$f.rc")" = "X" ]; then PROBLEMA="falta o es invalido el codigo de salida de la sesion $f"; return; fi
    done
    A0=$(marca "$TMP/a.out" T0); B0=$(marca "$TMP/b.out" T0); H0=$(marca "$TMP/h.out" H0); H1=$(marca "$TMP/h.out" H1)
    if [ -z "$A0" ] || [ -z "$B0" ]; then PROBLEMA="faltan las marcas de tiempo de arranque"; return; fi
    # La que retiene el bloqueo: codigo 0, sin errores, su marca H0 (tras tomar el bloqueo), H1 y la confirmacion HC xd
    if [ "$(leer_rc "$TMP/h.rc")" != "0" ] || ! sin_error "$TMP/h.out" || [ -z "$H0" ] || [ -z "$H1" ] || ! grep -q "^HC " "$TMP/h.out"; then PROBLEMA="la sesion que retiene el bloqueo fallo o no confirmo haberlo tomado"; return; fi
    if ! awk -v h0="$H0" -v h1="$H1" -v a0="$A0" -v b0="$B0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        PROBLEMA="las sesiones no esperaron juntas el bloqueo (H0=$H0 A0=$A0 B0=$B0 H1=$H1), la ronda no probo concurrencia"; return
    fi
}
# Codigo de salida guardado en un archivo: el numero, o X si el archivo falta o no es un entero (la ronda debe fallar) xd
leer_rc() { local v; v="$(cat "$1" 2>/dev/null | tr -d '[:space:]')"; case "$v" in ''|*[!0-9]*) echo X ;; *) echo "$v" ;; esac; }
# Una conexion fallida imprime "Sqlcmd: Error:" y no "Msg": se buscan los dos patrones xd
sin_error() { ! grep -qE "^Msg [0-9]+,|Sqlcmd: Error:" "$1"; }
# Sesion que debia tener exito: <salida> <archivo de codigo> [marca, por omision T1]: codigo 0, la marca y ningun error xd
exito() { [ "$(leer_rc "$2")" = "0" ] && grep -q "^${3:-T1}" "$1" && sin_error "$1"; }
# Sesion que debia ser rechazada: <salida> <archivo de codigo> <expresion de numeros de error> [marca de exito, por omision T1]: codigo distinto de cero,
# ningun "Sqlcmd: Error:", todos los "Msg" con un numero esperado (y al menos uno) y la marca de exito ausente xd
rechazo() {
    local rc; rc="$(leer_rc "$2")"
    [ "$rc" != "X" ] && [ "$rc" -ne 0 ] && ! grep -q "Sqlcmd: Error:" "$1" && ! grep -q "^${4:-T1}" "$1" \
        && grep -qE "^Msg ($3)," "$1" && ! grep -E "^Msg [0-9]+," "$1" | grep -qvE "^Msg ($3),"
}
# Lineas "V i n" de R4: las de un interbloqueo (n = 1205) y las de cualquier numero que no sea 0, 51075 ni 1205 (incluida una linea V mal formada) xd
validaciones_1205() { grep -E "^V [0-9]+ 1205$" "$1"; }
validaciones_inesperadas() { grep -E "^V " "$1" | grep -vE "^V [0-9]+ (0|51075|1205)$"; }
# Autoprueba de las comprobaciones: cada una debe rechazar los archivos defectuosos que una ronda podria producir xd
autoprueba_comprobaciones() {
    local d="$TMP" mal=0   # archivos sueltos en TMP (sin subdirectorio), para que la limpieza los borre
    printf 'T0 x\nT1 x\n' > "$d/ok.out"; echo 0 > "$d/ok.rc"
    printf 'T0 x\nMsg 51077, Level 16, State 1\n' > "$d/rech.out"; echo 1 > "$d/rech.rc"
    printf 'T0 x\nSqlcmd: Error: Microsoft ODBC Driver: Login timeout expired.\n' > "$d/conn.out"; echo 1 > "$d/conn.rc"
    printf 'T0 x\nT1 x\nMsg 51077, Level 16, State 1\n' > "$d/mixto.out"; echo 0 > "$d/mixto.rc"
    echo x1 > "$d/malo.rc"; : > "$d/vacio.rc"
    exito "$d/ok.out" "$d/ok.rc" || { echo "autoprueba: exito debia aceptar una sesion buena"; mal=1; }
    exito "$d/ok.out" "$d/rech.rc" && { echo "autoprueba: exito aceptaba un codigo distinto de cero"; mal=1; }
    exito "$d/ok.out" "$d/malo.rc" && { echo "autoprueba: exito aceptaba un codigo mal formado"; mal=1; }
    exito "$d/ok.out" "$d/vacio.rc" && { echo "autoprueba: exito aceptaba un codigo vacio"; mal=1; }
    exito "$d/ok.out" "$d/falta.rc" && { echo "autoprueba: exito aceptaba un codigo ausente"; mal=1; }
    exito "$d/mixto.out" "$d/mixto.rc" && { echo "autoprueba: exito aceptaba una salida con Msg"; mal=1; }
    exito "$d/conn.out" "$d/ok.rc" && { echo "autoprueba: exito aceptaba una salida con Sqlcmd: Error:"; mal=1; }
    rechazo "$d/rech.out" "$d/rech.rc" 51077 || { echo "autoprueba: rechazo debia aceptar un 51077"; mal=1; }
    rechazo "$d/rech.out" "$d/rech.rc" "51075|51076" && { echo "autoprueba: rechazo aceptaba otro numero de error"; mal=1; }
    rechazo "$d/rech.out" "$d/ok.rc" 51077 && { echo "autoprueba: rechazo aceptaba el codigo 0"; mal=1; }
    rechazo "$d/rech.out" "$d/malo.rc" 51077 && { echo "autoprueba: rechazo aceptaba un codigo mal formado"; mal=1; }
    rechazo "$d/conn.out" "$d/conn.rc" 51077 && { echo "autoprueba: rechazo aceptaba un fallo de conexion"; mal=1; }
    rechazo "$d/mixto.out" "$d/rech.rc" 51077 && { echo "autoprueba: rechazo aceptaba una salida con la marca de exito"; mal=1; }
    printf 'V 1 0\nV 2 1205\nV 3 51075\nV 4 547\nV 5 \nV 10 51075\n' > "$d/val.out"
    [ "$(validaciones_1205 "$d/val.out")" = "V 2 1205" ] || { echo "autoprueba: no se clasifico el 1205 atrapado como interbloqueo"; mal=1; }
    [ "$(validaciones_inesperadas "$d/val.out" | tr '\n' '|')" = "V 4 547|V 5 |" ] || { echo "autoprueba: no se clasificaron los numeros inesperados"; mal=1; }
    printf 'V 1 0\nV 2 51075\n' > "$d/valok.out"
    [ -z "$(validaciones_1205 "$d/valok.out")$(validaciones_inesperadas "$d/valok.out")" ] || { echo "autoprueba: 0 y 51075 se clasificaron como inesperados"; mal=1; }
    return $mal
}

if ! autoprueba_comprobaciones; then
    echo "FALLA: la autoprueba de las comprobaciones de la salida y del codigo de salida no paso"; exit 1
fi
echo "OK  autoprueba de las comprobaciones de salida y codigo de salida"

for ronda in $(seq 1 "$RONDAS"); do
  # La preparacion se reintenta con otro numero de corrida (hasta 5 veces) si un valor derivado de @run ya existe (50001) o si otra sesion inserto el
  # mismo valor entre la comprobacion y la insercion (2601 o 2627); la transaccion con XACT_ABORT no deja filas a medias xd
  INTENTO_SETUP=0
  while :; do
    INTENTO_SETUP=$((INTENTO_SETUP + 1))
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCid${RUN}"

    # Preparacion: un paciente con dos sesiones, un administrador con sesion y tres recepcionistas con su empleado xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
DECLARE @run int = ${RUN}, @r varchar(4) = '${RUN}', @hp varchar(255) = '${HP}';
-- Ningun valor derivado de @run puede existir ya, sea de esta prueba o de otra con el mismo esquema (prueba_concurrencia_inasistencia usa el mismo
-- correo ci<run> y el CURP PRUI<run>01...): numero de empleado, CURP, correo y tokens xd
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PCI-' + @r + '-%' OR curp LIKE 'PRUI' + @r + '%')
   OR EXISTS (SELECT 1 FROM dbo.cuenta_usuario WHERE correo_acceso = 'ci' + @r + '@prueba.local')
   OR EXISTS (SELECT 1 FROM dbo.sesion_usuario WHERE hash_token IN (HASHBYTES('SHA2_256', N'ci${RUN}-S1'), HASHBYTES('SHA2_256', N'ci${RUN}-S2'), HASHBYTES('SHA2_256', N'ci${RUN}-S3'),
                                                                    HASHBYTES('SHA2_256', N'ci${RUN}-S4'), HASHBYTES('SHA2_256', N'ci${RUN}-ADM'), HASHBYTES('SHA2_256', N'ci${RUN}-V'),
                                                                    HASHBYTES('SHA2_256', N'ci${RUN}-T2login')))
    THROW 50001, N'La corrida ya existe', 1;
-- Identificadores institucionales elegidos por consulta y no derivados de @run (antes REC-(80000 + 2*run + k) chocaba con los REC-9xxxx que dejan
-- prueba_llegadas, prueba_cancelaciones y prueba_inasistencia en la misma base): rango 70000-79999, que ninguna otra prueba usa (las demas usan
-- 00001, 80000+ y 90000+, y REC-99999 como identificador inexistente); el administrador y dos recepcionistas consecutivas, todos libres xd
DECLARE @nadm int, @nrec int, @busca int = 0;
WHILE 1 = 1
BEGIN
    SET @busca += 1;
    SET @nadm = 70000 + ABS(CHECKSUM(NEWID())) % 10000;
    SET @nrec = 70000 + ABS(CHECKSUM(NEWID())) % 9999;
    IF NOT EXISTS (SELECT 1 FROM dbo.cuenta_usuario
                   WHERE identificador_institucional IN ('ADM-' + CAST(@nadm AS varchar(5)), 'REC-' + CAST(@nrec + 1 AS varchar(5)), 'REC-' + CAST(@nrec + 2 AS varchar(5))))
        AND @nrec + 2 <= 79999
        BREAK;
    IF @busca >= 200 THROW 50002, N'No hay identificadores libres en el rango 70000-79999 de la prueba', 1;
END;
DECLARE @rolP tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), @rolR tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), @rolA tinyint = (SELECT id_rol FROM dbo.rol WHERE codigo = 'administrator');
DECLARE @id int, @e int, @ini datetime2(3) = SYSUTCDATETIME();
BEGIN TRANSACTION;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (@rolP, 'ci' + @r + '@prueba.local', @hp);
SET @id = SCOPE_IDENTITY();
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad) VALUES (@id, HASHBYTES('SHA2_256', N'ci${RUN}-S1'), @ini, @ini), (@id, HASHBYTES('SHA2_256', N'ci${RUN}-S2'), @ini, @ini), (@id, HASHBYTES('SHA2_256', N'ci${RUN}-S3'), @ini, @ini), (@id, HASHBYTES('SHA2_256', N'ci${RUN}-S4'), @ini, @ini);
-- Administrador con sesion (identificador ADM-7xxxx libre) xd
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES (@rolA, 'ADM-' + CAST(@nadm AS varchar(5)), @hp);
SET @id = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion) VALUES (@id, 'PCI-' + @r + '-0', N'Prueba', N'${PREF}A', 'PRUI' + @r + '00HABCDEA0', '2020-01-01');
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad) VALUES (@id, HASHBYTES('SHA2_256', N'ci${RUN}-ADM'), @ini, @ini);
-- Recepcionistas objetivo: T2 (baja contra inicio de sesion), T4 (validaciones contra baja y alta) xd
DECLARE @k int = 1;
WHILE @k <= 2
BEGIN
    INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena) VALUES (@rolR, 'REC-' + CAST(@nrec + @k AS varchar(5)), @hp);
    SET @id = SCOPE_IDENTITY();
    INSERT INTO dbo.empleado (id_cuenta_usuario, numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion) VALUES (@id, 'PCI-' + @r + '-' + CAST(@k AS varchar(2)), N'Prueba', N'${PREF}T' + CAST(@k AS varchar(2)), 'PRUI' + @r + '0' + CAST(@k AS char(1)) + 'HABCDEA0', '2020-01-01');
    SET @k += 1;
END;
INSERT INTO dbo.sesion_usuario (id_cuenta_usuario, hash_token, fecha_creacion, fecha_ultima_actividad)
SELECT e.id_cuenta_usuario, HASHBYTES('SHA2_256', N'ci${RUN}-V'), @ini, @ini FROM dbo.empleado AS e WHERE e.numero_empleado = 'PCI-' + @r + '-2';
COMMIT TRANSACTION;
SQL
    ST_SETUP=$?
    if [ "$ST_SETUP" -ne 0 ] && [ "$INTENTO_SETUP" -lt 5 ] && grep -qE "^Msg (50001|2601|2627)," "$TMP/setup.out"; then
        echo "AVISO ronda $ronda: la corrida $RUN choco con datos existentes ($(grep -oE '^Msg [0-9]+' "$TMP/setup.out" | head -1)); se elige otra"
        continue
    fi
    break
  done
    if [ "$ST_SETUP" -ne 0 ] || ! sin_error "$TMP/setup.out"; then
        echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi
    CTA_P=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE correo_acceso = 'ci${RUN}@prueba.local'" | head -1 | tr -d '\r')
    CTA_T2=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT e.id_cuenta_usuario FROM dbo.empleado e WHERE e.numero_empleado = 'PCI-${RUN}-1'" | head -1 | tr -d '\r')
    CTA_T4=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT e.id_cuenta_usuario FROM dbo.empleado e WHERE e.numero_empleado = 'PCI-${RUN}-2'" | head -1 | tr -d '\r')
    case "$CTA_P$CTA_T2$CTA_T4" in ''|*[!0-9]*) echo "FALLA ronda $ronda: no se obtuvieron las cuentas de la ronda (P=$CTA_P T2=$CTA_T2 T4=$CTA_T4)"; FALLAS=$((FALLAS + 1)); continue ;; esac
    [ -n "$CTA_P" ] && [ -n "$CTA_T2" ] && [ -n "$CTA_T4" ] || { echo "FALLA ronda $ronda: falta una cuenta de la ronda"; FALLAS=$((FALLAS + 1)); continue; }

    # ---------------- R1: dos cambios de contrasena con el mismo hash actual, sin revocar (CA-17) xd
    # Los parametros del EXEC no admiten funciones: se pasan por variables xd
    CUERPO_A="DECLARE @ta binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-S1'); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @ta, @hash_actual_verificado = '${HP}', @hash_nuevo = '${HA}', @revocar_otras = 0, @fecha_referencia = NULL;"
    CUERPO_B="DECLARE @tb binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-S2'); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @tb, @hash_actual_verificado = '${HP}', @hash_nuevo = '${HB}', @revocar_otras = 0, @fecha_referencia = NULL;"
    correr_dos "$CTA_P"
    verificar_espera
    FINAL=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE hash_contrasena WHEN '${HA}' THEN 'A' WHEN '${HB}' THEN 'B' ELSE '?' END FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = ${CTA_P}" | head -1 | tr -d '\r')
    EVENTOS=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = ${CTA_P} AND tipo_evento = 'password_changed'" | head -1 | tr -d '\r')
    OKA=0; OKB=0; exito "$TMP/a.out" "$TMP/a.rc" && OKA=1; exito "$TMP/b.out" "$TMP/b.rc" && OKB=1
    EA=0; EB=0; rechazo "$TMP/a.out" "$TMP/a.rc" 51077 && EA=1; rechazo "$TMP/b.out" "$TMP/b.rc" 51077 && EB=1
    if [ -n "$PROBLEMA" ]; then
        echo "FALLA ronda $ronda R1: $PROBLEMA"; FALLAS=$((FALLAS + 1))
    elif [ $((OKA + OKB)) -ne 1 ] || [ $((EA + EB)) -ne 1 ] || { [ "$OKA" -eq 1 ] && [ "$EA" -eq 1 ]; }; then
        echo "FALLA ronda $ronda R1: debia haber un exito y un 51077 (A ok=$OKA 51077=$EA, B ok=$OKB 51077=$EB)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif { [ "$OKA" -eq 1 ] && [ "$FINAL" != "A" ]; } || { [ "$OKB" -eq 1 ] && [ "$FINAL" != "B" ]; } || [ "$EVENTOS" != "1" ]; then
        echo "FALLA ronda $ronda R1: el hash final es '$FINAL' y hay $EVENTOS eventos password_changed (se esperaba el del ganador y 1)"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  ronda $ronda R1: un exito, un 51077, hash del ganador y un solo password_changed"
    fi

    # ---------------- R1b: lo mismo con la revocacion por omision: el que pierde recibe 51075 o 51077, nunca un segundo exito xd
    # El hash vigente ahora es el del ganador de R1 (HA o HB) xd
    VIGENTE="$([ "$FINAL" = "A" ] && echo "$HA" || echo "$HB")"
    CUERPO_A="DECLARE @ta binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-S3'); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @ta, @hash_actual_verificado = '${VIGENTE}', @hash_nuevo = '${HP}', @revocar_otras = 1, @fecha_referencia = NULL;"
    CUERPO_B="DECLARE @tb binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-S4'); EXEC dbo.usp_cambiar_contrasena_propia_con_referencia @hash_token = @tb, @hash_actual_verificado = '${VIGENTE}', @hash_nuevo = '${HP}', @revocar_otras = 1, @fecha_referencia = NULL;"
    correr_dos "$CTA_P"
    verificar_espera
    OKA=0; OKB=0; exito "$TMP/a.out" "$TMP/a.rc" && OKA=1; exito "$TMP/b.out" "$TMP/b.rc" && OKB=1
    PERD=0
    if { [ "$OKA" -eq 1 ] && rechazo "$TMP/b.out" "$TMP/b.rc" "51075|51077"; } || { [ "$OKB" -eq 1 ] && rechazo "$TMP/a.out" "$TMP/a.rc" "51075|51077"; }; then PERD=1; fi
    if [ -n "$PROBLEMA" ]; then
        echo "FALLA ronda $ronda R1b: $PROBLEMA"; FALLAS=$((FALLAS + 1))
    elif [ $((OKA + OKB)) -ne 1 ] || [ "$PERD" -ne 1 ]; then
        echo "FALLA ronda $ronda R1b: debia haber un exito y un rechazo 51075/51077 (A=$OKA B=$OKB)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  ronda $ronda R1b: con revocacion, un exito y un rechazo"
    fi

    # ---------------- R2: baja de la cuenta T2 contra su inicio de sesion (CA-13) xd
    CUERPO_A="DECLARE @ta binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-ADM'); EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @hash_token = @ta, @id_cuenta_objetivo = ${CTA_T2}, @activar = 0, @motivo = N'Prueba de concurrencia', @ip_cliente = NULL, @fecha_referencia = NULL;"
    CUERPO_B="DECLARE @tb binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-T2login'); EXEC dbo.usp_iniciar_sesion_con_referencia @id_cuenta = ${CTA_T2}, @hash_verificado = '${HP}', @hash_token = @tb, @ip_cliente = NULL, @minutos_vida_maxima = NULL, @hash_nuevo = NULL, @fecha_referencia = NULL;"
    correr_dos "$CTA_T2"
    verificar_espera
    RES=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST((SELECT activo FROM dbo.cuenta_usuario WHERE id_cuenta_usuario = ${CTA_T2}) AS varchar(2)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.sesion_usuario WHERE id_cuenta_usuario = ${CTA_T2} AND fecha_revocacion IS NULL) AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_cuenta_usuario = ${CTA_T2} AND tipo_evento = 'deactivated') AS varchar(5))" | head -1 | tr -d '\r')
    ACTIVO=$(echo "$RES" | awk '{print $1}'); VIVAS=$(echo "$RES" | awk '{print $2}'); BAJAS=$(echo "$RES" | awk '{print $3}')
    OKA=0; OKB=0; exito "$TMP/a.out" "$TMP/a.rc" && OKA=1; exito "$TMP/b.out" "$TMP/b.rc" && OKB=1
    E51076=0; rechazo "$TMP/b.out" "$TMP/b.rc" 51076 && E51076=1
    if [ -n "$PROBLEMA" ]; then
        echo "FALLA ronda $ronda R2: $PROBLEMA"; FALLAS=$((FALLAS + 1))
    elif [ "$OKA" -ne 1 ] || { [ "$OKB" -ne 1 ] && [ "$E51076" -ne 1 ]; }; then
        echo "FALLA ronda $ronda R2: la baja debia tener exito y el inicio exito o 51076 (baja=$OKA inicio=$OKB 51076=$E51076)"; sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif [ "$ACTIVO" != "0" ] || [ "$VIVAS" != "0" ] || [ "$BAJAS" != "1" ]; then
        echo "FALLA ronda $ronda R2: activo=$ACTIVO sesiones sin revocar=$VIVAS eventos deactivated=$BAJAS (se esperaba 0, 0 y 1)"; FALLAS=$((FALLAS + 1))
    else
        echo "OK  ronda $ronda R2: cuenta inactiva, ninguna sesion sin revocar (inicio: exito=$OKB, 51076=$E51076)"
    fi

    # ---------------- R4: 20 validaciones mientras otra sesion desactiva y reactiva la cuenta T4 xd
    rm -f "$TMP/v.out" "$TMP/t.out" "$TMP/v.rc" "$TMP/t.rc"
    BARRERA=$(barrera)
    ( sql > "$TMP/v.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
DECLARE @i int = 0, @n int, @tv binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-V');
WHILE @i < 20
BEGIN
    SET @i += 1; SET @n = 0;
    BEGIN TRY
        EXEC dbo.usp_validar_sesion @hash_token = @tv, @minutos_inactividad_personal = NULL, @minutos_inactividad_paciente = NULL, @en_red_hospital = 1;
    END TRY
    BEGIN CATCH
        SET @n = ERROR_NUMBER();
    END CATCH;
    PRINT 'V ' + CAST(@i AS varchar(3)) + ' ' + CAST(@n AS varchar(10));
    WAITFOR DELAY '00:00:00.120';
END;
SQL
      echo $? > "$TMP/v.rc" ) &
    ( sql > "$TMP/t.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
DECLARE @ta binary(32) = HASHBYTES('SHA2_256', N'ci${RUN}-ADM');
WAITFOR DELAY '00:00:00.700';
EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @hash_token = @ta, @id_cuenta_objetivo = ${CTA_T4}, @activar = 0, @motivo = N'Prueba R4 baja', @ip_cliente = NULL, @fecha_referencia = NULL;
WAITFOR DELAY '00:00:00.300';
EXEC dbo.usp_cambiar_estado_cuenta_recepcionista_con_referencia @hash_token = @ta, @id_cuenta_objetivo = ${CTA_T4}, @activar = 1, @motivo = N'Prueba R4 alta', @ip_cliente = NULL, @fecha_referencia = NULL;
PRINT 'T1 ok';
SQL
      echo $? > "$TMP/t.rc" ) &
    wait
    # Las validaciones atrapan su error y lo imprimen como "V i n", asi que un 1205 atrapado no aparece como "Msg 1205": se clasifica cada numero xd
    V1205="$(validaciones_1205 "$TMP/v.out")"; VRARAS="$(validaciones_inesperadas "$TMP/v.out")"
    if grep -q "BARRERA PERDIDA" "$TMP/v.out" "$TMP/t.out"; then
        echo "FALLA ronda $ronda R4: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1))
    elif grep -qE "^Msg 1205," "$TMP/v.out" "$TMP/t.out" || [ -n "$V1205" ]; then
        echo "FALLA ronda $ronda R4: interbloqueo (1205)"
        [ -n "$V1205" ] && printf '%s\n' "$V1205" | sed 's/^/  victima validacion: /'
        grep -E "^Msg 1205," "$TMP/v.out" | sed 's/^/  victima V: /'; grep -E "^Msg 1205," "$TMP/t.out" | sed 's/^/  victima baja o alta: /'
        FALLAS=$((FALLAS + 1))
    elif [ -n "$VRARAS" ]; then
        echo "FALLA ronda $ronda R4: validaciones con un numero de error inesperado (solo se admiten 0 y 51075)"; printf '%s\n' "$VRARAS" | sed 's/^/  /'
        FALLAS=$((FALLAS + 1))
    elif ! exito "$TMP/v.out" "$TMP/v.rc" V; then
        # Las validaciones atrapan su error y lo imprimen como "V i n": cualquier "Msg", "Sqlcmd: Error:" o codigo distinto de cero es una falla xd
        echo "FALLA ronda $ronda R4: la sesion de validaciones termino con error o con un codigo de salida invalido"; sed 's/^/  V: /' "$TMP/v.out" | head -20; FALLAS=$((FALLAS + 1))
    elif ! exito "$TMP/t.out" "$TMP/t.rc" "T1 ok"; then
        echo "FALLA ronda $ronda R4: la baja o el alta fallaron"; sed 's/^/  T: /' "$TMP/t.out"; FALLAS=$((FALLAS + 1))
    else
        NV=$(grep -c "^V " "$TMP/v.out"); NOK=$(grep -c "^V [0-9]* 0$" "$TMP/v.out"); NERR=$(grep -c "^V [0-9]* 51075$" "$TMP/v.out")
        # Monotonia: despues de la primera falla ninguna validacion vuelve a tener exito xd
        MONO=$(awk '/^V [0-9]+ /{ if ($3 != 0) visto = 1; else if (visto) malo = 1 } END { print malo ? "no" : "si" }' "$TMP/v.out")
        if [ "$NV" -ne 20 ] || [ $((NOK + NERR)) -ne 20 ]; then
            echo "FALLA ronda $ronda R4: se esperaban 20 validaciones con resultado 0 o 51075 (total=$NV exito=$NOK 51075=$NERR)"; FALLAS=$((FALLAS + 1))
        elif [ "$NOK" -lt 1 ] || [ "$NERR" -lt 1 ]; then
            echo "FALLA ronda $ronda R4: la ronda no mezclo antes y despues de la baja (exito=$NOK 51075=$NERR)"; FALLAS=$((FALLAS + 1))
        elif [ "$MONO" != "si" ]; then
            echo "FALLA ronda $ronda R4: una validacion tuvo exito despues de la baja"; FALLAS=$((FALLAS + 1))
        else
            echo "OK  ronda $ronda R4: sin interbloqueo; $NOK validaciones antes de la baja y $NERR rechazadas despues"
        fi
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas en $RONDAS rondas"
    exit 1
fi
echo "TOTAL $RONDAS rondas OK, 0 FALLA"
