#!/usr/bin/env bash
# Prueba de la migracion 012 (SPEC-015 CA-17 y CA-20): la detencion previa por datos que no cumplen y la migracion limpia, sobre una copia de prueba
# que esta en el estado de 001 a 011 con la semilla de 007. xd
# Uso: bash espanol/DB/pruebas/prueba_migracion_ventas_caja.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. La copia debe estar en el
# estado 001-011 (sin las columnas nuevas de 012); una copia ya migrada hace fallar la prueba de inmediato. xd
# Receta para esa copia (el repositorio no trae otra, porque 001 siempre crea Hospital): tomar el texto de hospital_completo.sql anterior a la linea
# "-- ===== Origen: 012_ventas_caja.sql", sustituir app_hospital por app_hospital_<x> y Hospital por Hospital_<x> (la <x> del nombre de la copia) y correrlo con
# sqlcmd -b -i; si algun USE Hospital; queda sin sustituir, no se corre. xd
# Tres rondas sobre esa copia: (a) un folio fuera de formato, (b) una venta con lineas verificadas que se contradicen, (c) la migracion limpia y su
# repeticion. En (a) y (b) 012 se manda a la copia sin su linea USE Hospital y SIN sqlcmd -b, para que cada lote posterior llegue como lo mandaria SSMS;
# la detencion debe aparecer como el error 50004 o 50005 y despues ningun cambio de esquema debe haber ocurrido. xd
# Cada ronda (a) y (b) restaura lo que cambio, de modo que la copia sigue en el estado 001-011 hasta la ronda (c). xd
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

AQUI="$(cd "$(dirname "$0")" && pwd)"
MIGRACION="$AQUI/../012_ventas_caja.sql"
[ -f "$MIGRACION" ] || { echo "FALLA: no existe $MIGRACION"; exit 2; }

# Ejecuta SQL por la entrada estandar en el contenedor de desarrollo, sobre la base de prueba; $@ son opciones de sqlcmd (por omision, con -b) xd
sql() {
    docker exec -i hospital-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -I -d "$DB" "$@"
}
# Igual, pero sin -b: los lotes posteriores a un error llegan igual, como en SSMS xd
sql_sin_b() {
    docker exec -i hospital-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -I -f 65001 -d "$DB" "$@"
}
# Con -b y la codificacion del archivo: se detiene en el primer error y el estado de salida lo delata (clave para la migracion limpia y su repeticion) xd
sql_estricto() {
    docker exec -i hospital-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -I -f 65001 -d "$DB" "$@"
}
q() { sql -h -1 -W -Q "SET NOCOUNT ON; $1" 2>&1 | head -1 | tr -d '\r'; }

# Segunda guarda por la conexion real, antes de cualquier escritura xd
NOMBRE_REAL="$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_NAME() COLLATE Latin1_General_CI_AS IN (N'Hospital', N'Hospital_tarea4', N'HospRevLleg', N'master', N'model', N'msdb', N'tempdb') THEN 'PROTEGIDA' ELSE 'OK' END" 2>&1 | head -1 | tr -d '\r')"
if [ "$NOMBRE_REAL" != "OK" ]; then
    echo "FALLA: la conexion resuelve una base protegida o no se pudo verificar ($NOMBRE_REAL)."; exit 2
fi

TMP="$(mktemp -d)" || { echo "FALLA: no se pudo crear el directorio temporal."; exit 2; }
# La limpieza borra dentro de TMP: nunca puede quedar vacio ni ser la raiz (revision de Codex de la PR 8) xd
case "$TMP" in /?*/?*) [ -d "$TMP" ] || { echo "FALLA: el directorio temporal no existe ($TMP)."; exit 2; } ;; *) echo "FALLA: directorio temporal invalido ($TMP)."; exit 2 ;; esac
alsalir() { case "$TMP" in /?*/?*) ;; *) return 0 ;; esac; rm -f "$TMP"/*; rmdir "$TMP" 2>/dev/null; }
trap alsalir EXIT
FALLAS=0
falla() { echo "FALLA: $1"; FALLAS=$((FALLAS + 1)); }
ok() { echo "OK  $1"; }

# 012 sin su linea USE Hospital; si queda cualquier USE, no se manda nunca xd
grep -v '^USE Hospital;[[:space:]]*$' "$MIGRACION" > "$TMP/012_sin_use.sql"
if grep -qiE '^[[:space:]]*USE[[:space:]]' "$TMP/012_sin_use.sql"; then
    echo "FALLA: el texto de 012 todavia tiene una linea USE; no se manda a ninguna base."; exit 2
fi

# Lista de objetos y columnas que 012 crea; en la copia 001-011 ninguno debe existir y las ocho columnas viejas deben estar xd
NUEVOS="N'verificacion_receta_venta', N'uq_venta_token_cobro', N'ck_venta_folio_formato', N'trg_movimiento_inventario_solo_insercion', N'trg_linea_venta_solo_insercion', N'trg_verificacion_receta_venta_solo_insercion', N'trg_venta_finalizada_inmutable', N'vw_existencias_caja', N'vw_busqueda_paciente_caja', N'vw_recibos_caja', N'vw_lineas_recibo_caja', N'vw_conciliacion_inventario', N'usp_buscar_receta_caja', N'usp_cobrar_venta', N'usp_cobrar_venta_con_referencia', N'usp_resolver_cajero', N'fn_cuenta_cajero'"
OCHO="('origen_receta'),('id_receta'),('nombre_prescriptor'),('cedula_prescriptor'),('fecha_prescripcion'),('accion_documento'),('id_cuenta_verifica_receta'),('fecha_verificacion_receta')"
# Devuelve 1 si la copia esta en el estado 001-011: las ocho columnas, ningun objeto nuevo, sin token_cobro y con las diez CHECK y las dos llaves viejas xd
estado_001_011() {
    q "SELECT CASE WHEN (SELECT COUNT(*) FROM (VALUES $OCHO) AS c(n) WHERE COL_LENGTH('dbo.linea_venta', c.n) IS NOT NULL) = 8
                    AND (SELECT COUNT(*) FROM sys.objects WHERE name IN ($NUEVOS)) = 0
                    AND (SELECT COUNT(*) FROM sys.indexes WHERE name = N'uq_venta_token_cobro') = 0
                    AND COL_LENGTH('dbo.venta', 'token_cobro') IS NULL
                    AND (SELECT COUNT(*) FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID(N'dbo.linea_venta')) = 15
                    AND (SELECT COUNT(*) FROM sys.foreign_keys WHERE parent_object_id = OBJECT_ID(N'dbo.linea_venta') AND name IN (N'fk_linea_venta_id_receta', N'fk_linea_venta_id_cuenta_verifica_receta')) = 2
               THEN 1 ELSE 0 END"
}

if [ "$(estado_001_011)" != "1" ]; then
    echo "FALLA: la copia $DB no esta en el estado 001-011 (ya tiene objetos de 012 o le faltan las columnas viejas); construya una copia nueva con la receta del encabezado."; exit 2
fi
FILAS_VERIF_ANTES=$(q "SELECT COUNT(*) FROM sys.objects WHERE type = 'U'")

# Una ronda de detencion previa: $1 nombre, $2 error esperado, $3 SQL que prepara los datos, $4 SQL que los restaura xd
ronda_detencion() {
    local nombre="$1" codigo="$2" preparar="$3" restaurar="$4"
    sql -Q "SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON; $preparar" > "$TMP/prep.out" 2>&1 || { falla "$nombre: no se pudieron preparar los datos"; sed 's/^/  /' "$TMP/prep.out"; return; }
    sql_sin_b < "$TMP/012_sin_use.sql" > "$TMP/mig.out" 2>&1
    if grep -q "Msg $codigo," "$TMP/mig.out"; then ok "$nombre: 012 se detuvo con el error $codigo"
    else falla "$nombre: no aparecio el error $codigo"; sed 's/^/  /' "$TMP/mig.out" | head -20; fi
    # Los lotes posteriores solo se compilan: un objeto que nombra la columna nueva o la tabla nueva, que no existen, da 207 (procedimiento), 208 (vista) u 8197
    # (disparador); es el ruido esperado de esa compilacion y no cambia nada. Cualquier otro error (ademas del de la detencion) falla la ronda. xd
    OTROS=$(grep -E "^(Msg [0-9]+,|Sqlcmd: Error)" "$TMP/mig.out" | grep -vE "Msg ($codigo|207|208|8197)," | head -3)
    if [ -n "$OTROS" ]; then falla "$nombre: aparecieron otros errores ademas del $codigo"; echo "$OTROS" | sed 's/^/  /'; else ok "$nombre: ningun otro error en los lotes siguientes (solo la compilacion 207, 208 y 8197 de los que nombran lo nuevo)"; fi
    # En una sesion nueva: nada cambio xd
    if [ "$(estado_001_011)" = "1" ] && [ "$(q "SELECT COUNT(*) FROM sys.objects WHERE type = 'U'")" = "$FILAS_VERIF_ANTES" ]; then
        ok "$nombre: tras la detencion siguen las ocho columnas y no existe ningun objeto, columna, restriccion ni disparador de 012"
    else falla "$nombre: la detencion dejo cambios de esquema"; fi
    sql -Q "SET NOCOUNT ON; SET QUOTED_IDENTIFIER ON; $restaurar" > "$TMP/rest.out" 2>&1 || { falla "$nombre: no se pudieron restaurar los datos"; sed 's/^/  /' "$TMP/rest.out"; }
}

# (a) Un folio de recibo fuera de formato: la comprobacion previa detiene la migracion con 50004 xd
FOLIO_ORIGINAL=$(q "SELECT folio_recibo FROM dbo.venta WHERE id_venta = (SELECT MIN(id_venta) FROM dbo.venta WHERE folio_recibo IS NOT NULL)")
ID_FOLIO=$(q "SELECT MIN(id_venta) FROM dbo.venta WHERE folio_recibo IS NOT NULL")
ronda_detencion "Ronda a (folio fuera de formato)" 50004 \
    "UPDATE dbo.venta SET folio_recibo = 'VTA-26-1' WHERE id_venta = $ID_FOLIO;" \
    "UPDATE dbo.venta SET folio_recibo = '$FOLIO_ORIGINAL' WHERE id_venta = $ID_FOLIO;"
[ "$(q "SELECT folio_recibo FROM dbo.venta WHERE id_venta = $ID_FOLIO")" = "$FOLIO_ORIGINAL" ] && ok "Ronda a: el folio quedo restaurado" || falla "Ronda a: el folio no quedo restaurado"

# (b) Una venta con dos lineas verificadas de origen distinto: la comprobacion previa la detiene con 50005. Se usa la venta de Metformina con Paracetamol xd
ID_VENTA_B=$(q "SELECT TOP (1) lv.id_venta FROM dbo.linea_venta lv JOIN dbo.medicamento m ON m.id_medicamento = lv.id_medicamento WHERE m.nombre = N'Metformina' AND lv.origen_receta IS NOT NULL ORDER BY lv.id_venta")
ID_LINEA_B=$(q "SELECT TOP (1) lv.id_linea_venta FROM dbo.linea_venta lv JOIN dbo.medicamento m ON m.id_medicamento = lv.id_medicamento WHERE lv.id_venta = $ID_VENTA_B AND m.nombre = N'Paracetamol'")
ID_RECETA_B=$(q "SELECT TOP (1) id_receta FROM dbo.receta WHERE estado = 'issued' ORDER BY id_receta")
if [ -z "$ID_VENTA_B" ] || [ -z "$ID_LINEA_B" ] || [ -z "$ID_RECETA_B" ]; then
    falla "Ronda b: faltan las filas de la semilla para armar el conflicto"
else
    ronda_detencion "Ronda b (lineas verificadas que se contradicen)" 50005 \
        "UPDATE lv SET origen_receta = 'hospital', id_receta = $ID_RECETA_B, accion_documento = 'stamped', id_cuenta_verifica_receta = (SELECT TOP (1) id_cuenta_verifica_receta FROM dbo.linea_venta WHERE id_venta = $ID_VENTA_B AND origen_receta IS NOT NULL), fecha_verificacion_receta = SYSUTCDATETIME() FROM dbo.linea_venta lv WHERE lv.id_linea_venta = $ID_LINEA_B;" \
        "UPDATE dbo.linea_venta SET origen_receta = NULL, id_receta = NULL, accion_documento = NULL, id_cuenta_verifica_receta = NULL, fecha_verificacion_receta = NULL WHERE id_linea_venta = $ID_LINEA_B;"
    [ "$(q "SELECT COUNT(*) FROM dbo.linea_venta WHERE id_linea_venta = $ID_LINEA_B AND origen_receta IS NULL")" = "1" ] && ok "Ronda b: la linea quedo restaurada" || falla "Ronda b: la linea no quedo restaurada"
fi

# (b2) Un antibiotico sin accion sobre el documento dentro de una venta con lineas verificadas: tambien es un conflicto (50005) xd
ID_VENTA_B2=$(q "SELECT TOP (1) lv.id_venta FROM dbo.linea_venta lv JOIN dbo.medicamento m ON m.id_medicamento = lv.id_medicamento WHERE m.nombre = N'Metformina' AND lv.origen_receta IS NOT NULL ORDER BY lv.id_venta")
ID_LINEA_B2=$(q "SELECT TOP (1) lv.id_linea_venta FROM dbo.linea_venta lv JOIN dbo.medicamento m ON m.id_medicamento = lv.id_medicamento WHERE lv.id_venta = $ID_VENTA_B2 AND m.nombre = N'Paracetamol'")
ID_ANTIB_B2=$(q "SELECT id_medicamento FROM dbo.medicamento WHERE nombre = N'Cefalexina'")
if [ -n "$ID_VENTA_B2" ] && [ -n "$ID_LINEA_B2" ] && [ -n "$ID_ANTIB_B2" ]; then
    # La linea de Paracetamol pasa a ser un antibiotico sin verificar dentro de una venta que si tiene lineas verificadas xd
    ronda_detencion "Ronda b2 (antibiotico sin accion sobre el documento)" 50005 \
        "UPDATE dbo.linea_venta SET id_medicamento = $ID_ANTIB_B2 WHERE id_linea_venta = $ID_LINEA_B2;" \
        "UPDATE dbo.linea_venta SET id_medicamento = (SELECT id_medicamento FROM dbo.medicamento WHERE nombre = N'Paracetamol') WHERE id_linea_venta = $ID_LINEA_B2;"
else
    falla "Ronda b2: faltan las filas de la semilla para armar el conflicto"
fi

# (c) Migracion limpia: sin errores, cinco filas, ocho columnas fuera; despues se repite y nada cambia xd
sql_estricto < "$TMP/012_sin_use.sql" > "$TMP/mig_c.out" 2>&1; RC_C=$?
if [ "$RC_C" -ne 0 ] || grep -qE "^(Msg [0-9]+,|Sqlcmd: Error)" "$TMP/mig_c.out"; then falla "Ronda c: la migracion limpia fallo (estado de salida $RC_C)"; grep -E "^(Msg [0-9]+,|Sqlcmd: Error)" -A2 "$TMP/mig_c.out" | head -12 | sed 's/^/  /'; else ok "Ronda c: la migracion limpia corre sin errores"; fi
CINCO=$(q "SELECT COUNT(*) FROM dbo.verificacion_receta_venta x JOIN dbo.venta v ON v.id_venta = x.id_venta WHERE v.token_cobro IS NULL AND x.origen_receta = 'external' AND x.id_receta IS NULL")
ANTIB=$(q "SELECT COUNT(*) FROM dbo.verificacion_receta_venta WHERE accion_documento = 'retained' AND registro_antibiotico_anotado = 1 AND vigencia_y_saldo_confirmados = 1")
VACIAS=$(q "SELECT COUNT(*) FROM dbo.verificacion_receta_venta WHERE accion_documento IS NULL AND registro_antibiotico_anotado IS NULL AND vigencia_y_saldo_confirmados IS NULL")
COLS=$(q "SELECT COUNT(*) FROM (VALUES $OCHO) AS c(n) WHERE COL_LENGTH('dbo.linea_venta', c.n) IS NOT NULL")
if [ "$CINCO" = "5" ] && [ "$ANTIB" = "1" ] && [ "$VACIAS" = "4" ] && [ "$COLS" = "0" ]; then ok "Ronda c: cinco filas (todas externas, una con retained y las dos marcas, cuatro con los tres campos vacios) y las ocho columnas fuera"
else falla "Ronda c: filas=$CINCO retained=$ANTIB vacias=$VACIAS columnasViejas=$COLS (se esperaba 5, 1, 4 y 0)"; fi
# La fila de la venta de Amoxicilina y la fecha de la venta de Metformina xd
DET=$(q "SELECT COUNT(*) FROM dbo.verificacion_receta_venta x JOIN dbo.venta v ON v.id_venta = x.id_venta JOIN dbo.linea_venta lv ON lv.id_venta = v.id_venta JOIN dbo.medicamento m ON m.id_medicamento = lv.id_medicamento WHERE m.nombre = N'Metformina' AND x.fecha_verificacion = DATEADD(minute, -2, v.fecha_finalizacion) AND x.id_cuenta_verifica = v.id_cuenta_cajero")
[ "$DET" = "1" ] && ok "Ronda c: la fila de Metformina toma el verificador y el instante de su linea verificada" || falla "Ronda c: la fila de Metformina no coincide ($DET)"
SNAP1=$(q "SELECT CONCAT((SELECT COUNT(*) FROM sys.objects), '/', (SELECT CHECKSUM_AGG(CHECKSUM(name, type)) FROM sys.objects), '/', (SELECT COUNT(*) FROM sys.columns WHERE object_id IN (OBJECT_ID(N'dbo.linea_venta'), OBJECT_ID(N'dbo.venta'), OBJECT_ID(N'dbo.verificacion_receta_venta'))), '/', (SELECT COUNT(*) FROM dbo.verificacion_receta_venta), '/', (SELECT COUNT(*) FROM dbo.venta), '/', (SELECT COUNT(*) FROM dbo.linea_venta))")
sql_estricto < "$TMP/012_sin_use.sql" > "$TMP/mig_c2.out" 2>&1; RC_C2=$?
if [ "$RC_C2" -ne 0 ] || grep -qE "^(Msg [0-9]+,|Sqlcmd: Error)" "$TMP/mig_c2.out"; then falla "Ronda c: la repeticion de 012 fallo (estado de salida $RC_C2)"; grep -E "^(Msg [0-9]+,|Sqlcmd: Error)" -A2 "$TMP/mig_c2.out" | head -12 | sed 's/^/  /'; else ok "Ronda c: la repeticion de 012 corre sin errores"; fi
SNAP2=$(q "SELECT CONCAT((SELECT COUNT(*) FROM sys.objects), '/', (SELECT CHECKSUM_AGG(CHECKSUM(name, type)) FROM sys.objects), '/', (SELECT COUNT(*) FROM sys.columns WHERE object_id IN (OBJECT_ID(N'dbo.linea_venta'), OBJECT_ID(N'dbo.venta'), OBJECT_ID(N'dbo.verificacion_receta_venta'))), '/', (SELECT COUNT(*) FROM dbo.verificacion_receta_venta), '/', (SELECT COUNT(*) FROM dbo.venta), '/', (SELECT COUNT(*) FROM dbo.linea_venta))")
[ "$SNAP1" = "$SNAP2" ] && ok "Ronda c: repetir 012 no cambia objetos, columnas ni filas ($SNAP1)" || falla "Ronda c: la repeticion cambio algo ($SNAP1 contra $SNAP2)"
FOLIOS_MAL=$(q "SELECT COUNT(*) FROM dbo.venta WHERE folio_recibo IS NOT NULL AND folio_recibo COLLATE Latin1_General_BIN2 NOT LIKE 'VTA-[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'")
[ "$FOLIOS_MAL" = "0" ] && ok "Ronda c: la restriccion de folio existe y ningun folio queda fuera de formato" || falla "Ronda c: hay folios fuera de formato"

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas"; exit 1
fi
echo "TOTAL migracion OK, 0 FALLA"
