#!/usr/bin/env bash
# Pruebas de concurrencia de "Active su cuenta" del exmenor (041_medico_paciente_publico.sql; D-68, D-45, D-67, D-133; orden de candados registro_curp, menor_curp, correo): xd
#   R1: la activacion contra la vinculacion de un tutor sobre la MISMA CURP el dia del cumpleanos 18 (la activacion ve ya la mayoria de edad y la vinculacion todavia el dia anterior):
#       al final la cuenta queda ligada y NO queda ningun vinculo de tutor activo; la activacion tiene exito siempre; la vinculacion tiene exito (y la activacion la termina) o recibe 51255.
#   R2: dos activaciones de la misma CURP con correos distintos: exactamente una tiene exito y la otra recibe 51308; queda una sola cuenta ligada y dos eventos de cuenta (account_created y adult_account_linked).
#   R3: dos activaciones de CURP distintas con el mismo correo: exactamente una tiene exito y la otra recibe 51078; el correo queda en una sola cuenta.
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_exmenor.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. Cada sesion se juzga por su codigo de salida, su marca de exito y su salida:
# una que debia tener exito necesita codigo 0, su marca y ningun "Msg" ni "Sqlcmd: Error:"; una rechazada, codigo distinto de cero y exactamente el numero esperado. Las dos sesiones arrancan en una barrera. xd
# Solo en una copia de prueba; deja sus filas de prueba en esa copia (las bitacoras son de solo insercion); cada ronda usa una corrida nueva (prefijo Prueba). RONDAS_EXMENOR (1 a 50, por omision 3) repite la prueba. xd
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

# Los archivos de cada ronda se sobrescriben con nombres fijos dentro de un directorio temporal propio; no se borra nada al salir (lo limpia el sistema) xd
TMP="$(mktemp -d)" || { echo "FALLA: no se pudo crear el directorio temporal."; exit 2; }
case "$TMP" in /?*/?*) [ -d "$TMP" ] || { echo "FALLA: el directorio temporal no existe ($TMP)."; exit 2; } ;; *) echo "FALLA: directorio temporal invalido ($TMP)."; exit 2 ;; esac
RONDAS="${RONDAS_EXMENOR:-3}"
case "$RONDAS" in ''|*[!0-9]*) echo "FALLA: RONDAS_EXMENOR debe ser un entero"; exit 2 ;; esac
if [ "$RONDAS" -lt 1 ] || [ "$RONDAS" -gt 50 ]; then echo "FALLA: RONDAS_EXMENOR debe estar entre 1 y 50"; exit 2; fi
FALLAS=0
HP='$argon2id$v=19$m=19456,t=2,p=1$cHJ1ZWJh$cHJ1ZWJhcHJ1ZWJh'

barrera() { sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r'; }
espera_sql() {
    echo "IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}'; ELSE PRINT 'BARRERA PERDIDA';"
}
leer_rc() { local v; v="$(cat "$1" 2>/dev/null | tr -d '[:space:]')"; case "$v" in ''|*[!0-9]*) echo X ;; *) echo "$v" ;; esac; }
sin_error() { ! grep -qE "^Msg [0-9]+,|Sqlcmd: Error:" "$1"; }
exito() { [ "$(leer_rc "$2")" = "0" ] && grep -q "^${3:-T1}" "$1" && sin_error "$1"; }
rechazo() {
    local rc; rc="$(leer_rc "$2")"
    [ "$rc" != "X" ] && [ "$rc" -ne 0 ] && ! grep -q "Sqlcmd: Error:" "$1" && ! grep -q "^${4:-T1}" "$1" \
        && grep -qE "^Msg ($3)," "$1" && ! grep -E "^Msg [0-9]+," "$1" | grep -qvE "^Msg ($3),"
}

# Dos sesiones que arrancan juntas en la barrera; cuerpos en CUERPO_A y CUERPO_B. Los archivos de la ronda anterior se vacian primero: un codigo de salida ausente debe fallar la ronda xd
correr_dos() {
    : > "$TMP/a.out"; : > "$TMP/b.out"; : > "$TMP/a.rc"; : > "$TMP/b.rc"
    BARRERA=$(barrera)
    ( sql > "$TMP/a.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
${CUERPO_A}
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
      echo $? > "$TMP/a.rc" ) &
    ( sql > "$TMP/b.out" 2>&1 <<SQL
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
$(espera_sql)
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
${CUERPO_B}
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
      echo $? > "$TMP/b.rc" ) &
    wait
}
# Comprobaciones comunes: nadie llego tarde, nadie perdio la conexion, ningun interbloqueo ni llave duplicada; deja en $PROBLEMA el motivo xd
verificar_comun() {
    PROBLEMA=""
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out"; then PROBLEMA="una sesion llego tarde a la barrera"; return; fi
    if grep -q "Sqlcmd: Error:" "$TMP/a.out" "$TMP/b.out"; then PROBLEMA="una sesion no pudo conectarse (Sqlcmd: Error:)"; return; fi
    if grep -qE "^Msg 1205," "$TMP/a.out" "$TMP/b.out"; then PROBLEMA="interbloqueo (1205)"; return; fi
    if grep -qE "^Msg (2601|2627)," "$TMP/a.out" "$TMP/b.out"; then PROBLEMA="llave duplicada (2601 o 2627)"; return; fi
    for f in a b; do
        if [ "$(leer_rc "$TMP/$f.rc")" = "X" ]; then PROBLEMA="falta o es invalido el codigo de salida de la sesion $f"; return; fi
    done
}
# Un exmenor elegible: un adulto que cumple 18 el 2027-03-10, sin cuenta, con un vinculo terminado por desvinculacion con una tutora que tiene cuenta y paciente propios.
# Imprime "FIX <curp> <cuenta_tutora> <id_paciente> <correo>" xd
fixture() {
    local ronda="$1" k="$2" letra
    case "$k" in 1) letra=A ;; 2) letra=B ;; 3) letra=C ;; *) letra=D ;; esac
    sql -h -1 -W <<SQL | grep '^FIX ' | head -1 | tr -d '\r'
SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON;
DECLARE @run int = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
WHILE EXISTS (SELECT 1 FROM dbo.paciente WHERE curp LIKE 'PMPC' + CAST(@run AS char(4)) + '%')
    SET @run = 1000 + ABS(CHECKSUM(NEWID())) % 8900;
DECLARE @curp char(18) = 'PMPC' + CAST(@run AS char(4)) + RIGHT('0' + CAST(${ronda} AS varchar(2)), 2) + 'HABCD${letra}A0';
DECLARE @curp_t char(18) = 'PMPT' + CAST(@run AS char(4)) + RIGHT('0' + CAST(${ronda} AS varchar(2)), 2) + 'HABCD${letra}A0';
DECLARE @correo nvarchar(100) = N'exmc${k}x' + CAST(@run AS nvarchar(4)) + N'r${ronda}@prueba.local';
DECLARE @cta_t int, @id_p int, @id_tutor int;
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'patient'), N'tutc${k}x' + CAST(@run AS nvarchar(4)) + N'r${ronda}@prueba.local', 'x');
SET @cta_t = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, genero, curp) VALUES (@cta_t, N'Prueba', N'TutoraExm${k}x' + CAST(@run AS nvarchar(4)), '1980-01-01', 'female', @curp_t);
INSERT INTO dbo.tutor (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, genero) VALUES (@cta_t, N'Prueba', N'TutoraExm${k}x' + CAST(@run AS nvarchar(4)), '1980-01-01', 'female');
SET @id_tutor = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (nombre, apellido_paterno, fecha_nacimiento, genero, curp) VALUES (N'Prueba', N'ExmenorConc${k}x' + CAST(@run AS nvarchar(4)), '2009-03-10', 'female', @curp);
SET @id_p = SCOPE_IDENTITY();
INSERT INTO dbo.paciente_tutor (id_paciente, id_tutor, parentesco, id_cuenta_vincula, fecha_vinculacion, activo, fecha_desvinculacion, id_cuenta_desvincula, motivo_fin)
VALUES (@id_p, @id_tutor, N'Madre', @cta_t, '2020-01-01', 0, '2024-01-01', @cta_t, 'unlinked');
PRINT 'FIX ' + @curp + ' ' + CAST(@cta_t AS varchar(12)) + ' ' + CAST(@id_p AS varchar(12)) + ' ' + @correo;
SQL
}
# Cuerpo de la activacion: <curp> <correo>; el 2027-03-10 a mediodia local ya cumplio 18 xd
activar() { echo "EXEC dbo.usp_activar_cuenta_exmenor_con_referencia @curp = '$1', @correo = N'$2', @hash_contrasena = '$HP', @fecha_referencia = '2027-03-10T18:00:00';"; }
# Cuerpo de la vinculacion de la tutora, un dia antes del cumpleanos (todavia es menor) xd
vincular() { echo "EXEC dbo.usp_vincular_menor_tutor_con_referencia @id_cuenta_actor = $1, @curp = '$2', @nombre = N'Prueba', @apellido_paterno = N'ExmenorConc', @fecha_nacimiento = '2009-03-10', @genero = 'female', @parentesco = N'Madre', @fecha_referencia = '2027-03-09T18:00:00';"; }
consulta() { sql -h -1 -W -Q "SET NOCOUNT ON; $1" | head -1 | tr -d '\r'; }
fallar() { echo "FALLA $1 ronda $2: $3"; FALLAS=$((FALLAS + 1)); }
mostrar() { sed 's/^/  A: /' "$TMP/a.out" | head -8; sed 's/^/  B: /' "$TMP/b.out" | head -8; }

ronda_n=1
while [ "$ronda_n" -le "$RONDAS" ]; do
    # ---- R1: activacion contra vinculacion sobre la misma CURP xd
    F1="$(fixture "$ronda_n" 1)"; set -- $F1
    if [ "${1:-}" != "FIX" ] || [ -z "${5:-}" ]; then fallar R1 "$ronda_n" "no se pudo sembrar el exmenor"; ronda_n=$((ronda_n + 1)); continue; fi
    CURP="$2"; CTA_T="$3"; ID_P="$4"; CORREO="$5"
    CUERPO_A="$(activar "$CURP" "$CORREO")"; CUERPO_B="$(vincular "$CTA_T" "$CURP")"
    correr_dos; verificar_comun
    if [ -z "$PROBLEMA" ]; then
        if ! exito "$TMP/a.out" "$TMP/a.rc"; then PROBLEMA="la activacion debia tener exito"; fi
        if [ -z "$PROBLEMA" ] && ! exito "$TMP/b.out" "$TMP/b.rc" && ! rechazo "$TMP/b.out" "$TMP/b.rc" "51255"; then PROBLEMA="la vinculacion no tuvo exito ni dio 51255"; fi
    fi
    if [ -z "$PROBLEMA" ]; then
        ESTADO="$(consulta "SELECT CAST(CASE WHEN p.id_cuenta_usuario IS NOT NULL THEN 1 ELSE 0 END AS varchar(1)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.paciente_tutor WHERE id_paciente = p.id_paciente AND activo = 1) AS varchar(5)) FROM dbo.paciente AS p WHERE p.id_paciente = ${ID_P}")"
        [ "$ESTADO" = "1 0" ] || PROBLEMA="al final debia haber cuenta ligada y ningun vinculo activo (obtenido: $ESTADO)"
    fi
    if [ -n "$PROBLEMA" ]; then fallar R1 "$ronda_n" "$PROBLEMA"; mostrar
    else
        if exito "$TMP/b.out" "$TMP/b.rc"; then QUIEN="la vinculacion gano y la activacion la termino"; else QUIEN="la vinculacion recibio 51255"; fi
        echo "OK   R1 ronda $ronda_n: cuenta ligada y ningun vinculo activo ($QUIEN)"
    fi

    # ---- R2: dos activaciones de la misma CURP con correos distintos xd
    F2="$(fixture "$ronda_n" 2)"; set -- $F2
    if [ "${1:-}" != "FIX" ] || [ -z "${5:-}" ]; then fallar R2 "$ronda_n" "no se pudo sembrar el exmenor"; ronda_n=$((ronda_n + 1)); continue; fi
    CURP="$2"; ID_P="$4"; CORREO="$5"
    CUERPO_A="$(activar "$CURP" "a${CORREO}")"; CUERPO_B="$(activar "$CURP" "b${CORREO}")"
    correr_dos; verificar_comun
    if [ -z "$PROBLEMA" ]; then
        if exito "$TMP/a.out" "$TMP/a.rc" && rechazo "$TMP/b.out" "$TMP/b.rc" "51308"; then :
        elif exito "$TMP/b.out" "$TMP/b.rc" && rechazo "$TMP/a.out" "$TMP/a.rc" "51308"; then :
        else PROBLEMA="debia ganar exactamente una activacion y la otra dar 51308"; fi
    fi
    if [ -z "$PROBLEMA" ]; then
        ESTADO="$(consulta "SELECT CAST((SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE correo_acceso IN (N'a${CORREO}', N'b${CORREO}')) AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_evento_cuenta WHERE id_paciente = ${ID_P} AND tipo_evento IN ('account_created', 'adult_account_linked')) AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.paciente_tutor WHERE id_paciente = ${ID_P} AND activo = 1) AS varchar(5))")"
        [ "$ESTADO" = "1 2 0" ] || PROBLEMA="debia quedar una cuenta, dos eventos y ningun vinculo activo (obtenido: $ESTADO)"
    fi
    if [ -n "$PROBLEMA" ]; then fallar R2 "$ronda_n" "$PROBLEMA"; mostrar; else echo "OK   R2 ronda $ronda_n: una activacion gano y la otra recibio 51308"; fi

    # ---- R3: dos CURP distintas con el mismo correo xd
    F3="$(fixture "$ronda_n" 3)"; F4="$(fixture "$ronda_n" 4)"
    set -- $F3; CURP_A="${2:-}"; PA="${4:-}"; CORREO="${5:-}"
    set -- $F4; CURP_B="${2:-}"; PB="${4:-}"
    if [ -z "$CURP_A" ] || [ -z "$CURP_B" ] || [ -z "$CORREO" ]; then fallar R3 "$ronda_n" "no se pudo sembrar el exmenor"; ronda_n=$((ronda_n + 1)); continue; fi
    CUERPO_A="$(activar "$CURP_A" "$CORREO")"; CUERPO_B="$(activar "$CURP_B" "$CORREO")"
    correr_dos; verificar_comun
    if [ -z "$PROBLEMA" ]; then
        if exito "$TMP/a.out" "$TMP/a.rc" && rechazo "$TMP/b.out" "$TMP/b.rc" "51078"; then :
        elif exito "$TMP/b.out" "$TMP/b.rc" && rechazo "$TMP/a.out" "$TMP/a.rc" "51078"; then :
        else PROBLEMA="debia ganar exactamente una activacion y la otra dar 51078"; fi
    fi
    if [ -z "$PROBLEMA" ]; then
        ESTADO="$(consulta "SELECT CAST((SELECT COUNT(*) FROM dbo.cuenta_usuario WHERE correo_acceso = N'${CORREO}') AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.paciente WHERE id_paciente IN (${PA}, ${PB}) AND id_cuenta_usuario IS NOT NULL) AS varchar(5))")"
        [ "$ESTADO" = "1 1" ] || PROBLEMA="debia quedar una cuenta con ese correo ligada a un solo paciente (obtenido: $ESTADO)"
    fi
    if [ -n "$PROBLEMA" ]; then fallar R3 "$ronda_n" "$PROBLEMA"; mostrar; else echo "OK   R3 ronda $ronda_n: una activacion gano y la otra recibio 51078"; fi
    ronda_n=$((ronda_n + 1))
done

if [ "$FALLAS" -ne 0 ]; then echo "FALLA: $FALLAS ronda(s) fallaron"; exit 1; fi
echo "TOTAL concurrencia del exmenor: $RONDAS ronda(s) de R1, R2 y R3 sin fallas"
