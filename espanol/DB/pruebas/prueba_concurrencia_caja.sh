#!/usr/bin/env bash
# Prueba de concurrencia de la venta en caja (SPEC-015 CA-08 y CA-22): cinco escenarios en tres rondas. Una tercera sesion retiene el candado y las dos
# sesiones bajo prueba arrancan mientras lo retiene y antes de que lo suelte; si no, la ronda falla porque no probo concurrencia. xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_caja.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta. Las ventas, lineas y movimientos son de solo
# insercion (RN-61): la prueba no desactiva disparadores ni borra filas; cada ronda usa un numero de corrida nuevo (prefijo PruebaCaja). xd
# Escenarios: (1) ultima unidad entre dos ventas de fichas distintas, (2) dos ventas con las lineas en orden cruzado, (3) el mismo token en dos solicitudes,
# (4) una venta contra un ajuste de inventario del administrador, (5) dos ventas de medicamentos distintos cuyas fases de escritura se traslapan. xd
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

# Lo que cuenta como exito de una venta (un recibo) y de un ajuste, y lo que cada sesion de un escenario debe hacer: A_OK/B_OK expresion de exito, A_RECH/B_RECH
# numero de error si se espera rechazo (vacio si se espera exito) xd
RE_RECIBO='^[0-9]+\|VTA-[0-9]{4}-[0-9]{6}\|'
RE_AJUSTE='^OKAJUSTE'
A_OK=''; A_RECH=''; B_OK=''; B_RECH=''

# Consulta de un solo valor xd
q() { sql -h -1 -W -Q "SET NOCOUNT ON; $1" 2>&1 | head -1 | tr -d '\r'; }

# Crea un medicamento de fraccion VI con una entrada de inventario; $1 sufijo, $2 existencia xd
crear_med() {
    sql > "$TMP/med.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @id int;
EXEC dbo.usp_crear_medicamento @identificador_administrador = 'ADM-00001', @nombre = N'${PREF}$1', @presentacion = N'caja', @unidad_venta = N'pieza', @precio_unitario = 10.00, @clase_dispensacion = 'VI';
SELECT @id = id_medicamento FROM dbo.medicamento WHERE nombre = N'${PREF}$1';
EXEC dbo.usp_registrar_entrada_inventario @identificador_administrador = 'ADM-00001', @id_medicamento = @id, @cantidad = $2, @motivo = N'Entrada de prueba de concurrencia';
SQL
    [ $? -eq 0 ] || { echo "FALLA: no se pudo crear el medicamento $1"; sed 's/^/  /' "$TMP/med.out"; return 1; }
    q "SELECT id_medicamento FROM dbo.medicamento WHERE nombre = N'${PREF}$1'"
}

# Una venta en una sesion: espera la barrera, marca T0 y cobra por el envoltorio de la aplicacion xd
sesion_venta() {
    sql -W -s '|' -h -1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_cobrar_venta @identificador_cajero = 'CAJ-00001', @token_cobro = '$1', @nombre_cliente = N'Comprador concurrencia', @lineas = N'$2', @total_esperado = $3;
SQL
}

# Un ajuste negativo del administrador en una sesion xd
sesion_ajuste() {
    sql -W -s '|' -h -1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_registrar_ajuste_inventario @identificador_administrador = 'ADM-00001', @id_medicamento = $1, @cantidad = -$2, @motivo = N'Ajuste de prueba de concurrencia';
PRINT 'OKAJUSTE';
SQL
}

# Tercera sesion: toma los renglones de medicamento (UPDLOCK, HOLDLOCK) en la barrera y los suelta 1.5 s despues; $1 y $2 son ids (el segundo puede ir vacio) xd
retener_filas() {
    local segundo=""
    [ -n "${2:-}" ] && segundo="SELECT @x = m.existencia FROM dbo.medicamento AS m WITH (UPDLOCK, HOLDLOCK) WHERE m.id_medicamento = $2;"
    sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
DECLARE @x int;
SELECT @x = m.existencia FROM dbo.medicamento AS m WITH (UPDLOCK, HOLDLOCK) WHERE m.id_medicamento = $1;
$segundo
PRINT 'H0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
WAITFOR DELAY '00:00:01.500';
PRINT 'H1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
COMMIT TRANSACTION;
SQL
}

# Tercera sesion del escenario 3: toma el candado de aplicacion del token xd
retener_token() {
    sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
BEGIN TRANSACTION;
DECLARE @rc int;
EXEC @rc = sys.sp_getapplock @Resource = N'venta_token_$1', @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
IF @rc < 0 THROW 50002, N'No se obtuvo el candado del token', 1;
PRINT 'H0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
WAITFOR DELAY '00:00:01.500';
PRINT 'H1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
COMMIT TRANSACTION;
SQL
}

# Marca de tiempo en segundos del dia a partir de una linea "T0 aaaa-mm-dd hh:mm:ss.fff" xd
marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }
# 1 si la sesion devolvio un recibo (una fila que empieza con el id y el folio VTA) xd
con_recibo() { grep -qE '^[0-9]+\|VTA-[0-9]{4}-[0-9]{6}\|' "$1" && echo 1 || echo 0; }
# alreadyCollected del recibo de la sesion (ultimo campo de la fila) xd
ya_cobrada() { grep -E '^[0-9]+\|VTA-[0-9]{4}-[0-9]{6}\|' "$1" | head -1 | awk -F'|' '{print $NF}'; }

# Lanza tercera sesion y las dos de prueba con una barrera comun; $1 funcion de la tercera sesion con sus argumentos ya expandidos en HOLDER_CMD xd
lanzar() {
    BARRERA=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r')
    ( eval "$HOLDER_CMD" > "$TMP/h.out" 2>&1; echo $? > "$TMP/h.rc" ) &
    ( eval "$A_CMD" > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( eval "$B_CMD" > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait
}

# Comprobaciones comunes: barrera, interbloqueo y que las dos sesiones esperaron juntas a la tercera. Devuelve 0 si pasan, 1 si no xd
comunes() {
    local ronda=$1 esc=$2
    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then
        echo "FALLA ronda $ronda escenario $esc: una sesion llego tarde a la barrera"; return 1
    fi
    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda escenario $esc: interbloqueo (1205)"; return 1
    fi
    local a0 b0 h0 h1
    a0=$(marca "$TMP/a.out" T0); b0=$(marca "$TMP/b.out" T0); h0=$(marca "$TMP/h.out" H0); h1=$(marca "$TMP/h.out" H1)
    if [ -z "$a0" ] || [ -z "$b0" ]; then
        echo "FALLA ronda $ronda escenario $esc: faltan las marcas de tiempo de arranque"; return 1
    fi
    if [ "$(cat "$TMP/h.rc")" -ne 0 ] || [ -z "$h0" ] || [ -z "$h1" ]; then
        echo "FALLA ronda $ronda escenario $esc: la sesion que retiene el candado fallo"; sed 's/^/  H: /' "$TMP/h.out"; return 1
    fi
    if ! awk -v h0="$h0" -v h1="$h1" -v a0="$a0" -v b0="$b0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        echo "FALLA ronda $ronda escenario $esc: las sesiones no arrancaron con el candado retenido (H0=$h0 A0=$a0 B0=$b0 H1=$h1), la ronda no probo concurrencia"; return 1
    fi
    local motivo
    if ! motivo=$(estado_sesion a "$A_OK" "$A_RECH"); then echo "FALLA ronda $ronda escenario $esc: $motivo"; return 1; fi
    if ! motivo=$(estado_sesion b "$B_OK" "$B_RECH"); then echo "FALLA ronda $ronda escenario $esc: $motivo"; return 1; fi
    return 0
}

# Estado de una sesion bajo prueba: $1 a o b, $2 expresion de lo que cuenta como exito, $3 numero de error esperado si se espera rechazo (vacio si debe tener exito).
# Exito: estado de salida 0 y ningun error en la salida. Rechazo: estado distinto de cero, el numero exacto y sin exito en la salida. Un archivo de estado
# ausente o mal formado falla la ronda (revision de Codex de la PR 8). Devuelve 0 si cumple, 1 si no; escribe el motivo xd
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

volcar() { sed 's/^/  A: /' "$TMP/a.out"; sed 's/^/  B: /' "$TMP/b.out"; }

for ronda in $(seq 1 "$RONDAS"); do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaCaja${RUN}"
    HAY=$(q "SELECT COUNT(*) FROM dbo.medicamento WHERE nombre LIKE N'${PREF}%'")
    if [ "$HAY" != "0" ]; then
        echo "FALLA ronda $ronda: la corrida $RUN ya existe"; FALLAS=$((FALLAS + 1)); continue
    fi
    TK="cc${RUN}"

    # Preparacion: medicamentos de cada escenario; todos a 10.00 xd
    X1=$(crear_med X1 1) && X2=$(crear_med X2 10) && Y2=$(crear_med Y2 10) && X3=$(crear_med X3 10) && X4=$(crear_med X4 5) && X5=$(crear_med X5 10) && Y5=$(crear_med Y5 10)
    if [ $? -ne 0 ] || [ -z "$X1" ] || [ -z "$Y5" ]; then
        echo "FALLA ronda $ronda: la preparacion fallo"; FALLAS=$((FALLAS + 1)); continue
    fi
    # Orden de ids: en el escenario 2 el primer medicamento debe ser el de id menor xd
    LINEA() { printf '[{"idMedicamento":%s,"cantidad":%s}' "$1" "$2"; [ -n "${3:-}" ] && printf ',{"idMedicamento":%s,"cantidad":%s}' "$3" "$4"; printf ']'; }
    RONDA_OK=1

    # ---- Escenario 1: la ultima unidad entre dos ventas con fichas distintas ---- xd
    HOLDER_CMD="retener_filas $X1"
    A_CMD="sesion_venta ${TK}s1a '$(LINEA $X1 1)' 10.00"
    B_CMD="sesion_venta ${TK}s1b '$(LINEA $X1 1)' 10.00"
    A_OK=$RE_RECIBO; B_OK=$RE_RECIBO; A_RECH=51030; B_RECH=51030
    lanzar
    # La ganadora se decide por el recibo; la otra debe traer el rechazo 51030 xd
    if grep -qE "$RE_RECIBO" "$TMP/a.out"; then A_RECH=''; else B_RECH=''; fi
    if ! comunes "$ronda" 1; then RONDA_OK=0
    else
        OKS=$(( $(con_recibo "$TMP/a.out") + $(con_recibo "$TMP/b.out") ))
        E=0; grep -q "Msg 51030," "$TMP/a.out" && E=$((E + 1)); grep -q "Msg 51030," "$TMP/b.out" && E=$((E + 1))
        STOCK=$(q "SELECT existencia FROM dbo.medicamento WHERE id_medicamento = $X1")
        VENTAS=$(q "SELECT COUNT(*) FROM dbo.venta WHERE token_cobro LIKE '${TK}s1%'")
        if [ "$OKS" -ne 1 ] || [ "$E" -ne 1 ] || [ "$STOCK" != "0" ] || [ "$VENTAS" != "1" ]; then
            echo "FALLA ronda $ronda escenario 1: exitos=$OKS rechazos51030=$E existencia=$STOCK ventas=$VENTAS (se esperaba 1, 1, 0 y 1)"; volcar; RONDA_OK=0
        fi
    fi

    # ---- Escenario 2: lineas en orden cruzado ---- xd
    HOLDER_CMD="retener_filas $X2"
    A_CMD="sesion_venta ${TK}s2a '$(LINEA $X2 1 $Y2 1)' 20.00"
    B_CMD="sesion_venta ${TK}s2b '$(LINEA $Y2 1 $X2 1)' 20.00"
    A_OK=$RE_RECIBO; B_OK=$RE_RECIBO; A_RECH=''; B_RECH=''
    lanzar
    if ! comunes "$ronda" 2; then RONDA_OK=0
    else
        OKS=$(( $(con_recibo "$TMP/a.out") + $(con_recibo "$TMP/b.out") ))
        SX=$(q "SELECT existencia FROM dbo.medicamento WHERE id_medicamento = $X2"); SY=$(q "SELECT existencia FROM dbo.medicamento WHERE id_medicamento = $Y2")
        ORD=$(q "SELECT (SELECT COUNT(*) FROM dbo.linea_venta lv JOIN dbo.venta v ON v.id_venta = lv.id_venta WHERE (v.token_cobro = '${TK}s2a' AND ((lv.numero_linea = 1 AND lv.id_medicamento = $X2) OR (lv.numero_linea = 2 AND lv.id_medicamento = $Y2))) OR (v.token_cobro = '${TK}s2b' AND ((lv.numero_linea = 1 AND lv.id_medicamento = $Y2) OR (lv.numero_linea = 2 AND lv.id_medicamento = $X2))))")
        if grep -qE "Msg 51010," "$TMP/a.out" "$TMP/b.out"; then
            echo "FALLA ronda $ronda escenario 2: una venta recibio 51010 (el CATCH mapea 1205 a 51010)"; volcar; RONDA_OK=0
        elif [ "$OKS" -ne 2 ] || [ "$SX" != "8" ] || [ "$SY" != "8" ] || [ "$ORD" != "4" ]; then
            echo "FALLA ronda $ronda escenario 2: exitos=$OKS existencias=$SX/$SY ordenes=$ORD (se esperaba 2, 8/8 y 4)"; volcar; RONDA_OK=0
        fi
    fi

    # ---- Escenario 3: el mismo token en dos solicitudes ---- xd
    HOLDER_CMD="retener_token ${TK}s3"
    A_CMD="sesion_venta ${TK}s3 '$(LINEA $X3 1)' 10.00"
    B_CMD="sesion_venta ${TK}s3 '$(LINEA $X3 1)' 10.00"
    A_OK=$RE_RECIBO; B_OK=$RE_RECIBO; A_RECH=''; B_RECH=''
    lanzar
    if ! comunes "$ronda" 3; then RONDA_OK=0
    else
        OKS=$(( $(con_recibo "$TMP/a.out") + $(con_recibo "$TMP/b.out") ))
        YA=0; [ "$(ya_cobrada "$TMP/a.out")" = "1" ] && YA=$((YA + 1)); [ "$(ya_cobrada "$TMP/b.out")" = "1" ] && YA=$((YA + 1))
        STOCK=$(q "SELECT existencia FROM dbo.medicamento WHERE id_medicamento = $X3")
        VENTAS=$(q "SELECT COUNT(*) FROM dbo.venta WHERE token_cobro = '${TK}s3'")
        if [ "$OKS" -ne 2 ] || [ "$YA" -ne 1 ] || [ "$STOCK" != "9" ] || [ "$VENTAS" != "1" ]; then
            echo "FALLA ronda $ronda escenario 3: recibos=$OKS yaCobrada=$YA existencia=$STOCK ventas=$VENTAS (se esperaba 2, 1, 9 y 1)"; volcar; RONDA_OK=0
        fi
    fi

    # ---- Escenario 4: una venta contra un ajuste del administrador ---- xd
    HOLDER_CMD="retener_filas $X4"
    A_CMD="sesion_venta ${TK}s4 '$(LINEA $X4 5)' 50.00"
    B_CMD="sesion_ajuste $X4 5"
    A_OK=$RE_RECIBO; B_OK=$RE_AJUSTE; A_RECH=51030; B_RECH=51048
    lanzar
    # Gana la venta o gana el ajuste: el que gano no se rechaza y el otro trae su error xd
    if grep -qE "$RE_RECIBO" "$TMP/a.out"; then A_RECH=''; else B_RECH=''; fi
    if ! comunes "$ronda" 4; then RONDA_OK=0
    else
        OKA=$(con_recibo "$TMP/a.out"); OKB=0; grep -q "^OKAJUSTE" "$TMP/b.out" && OKB=1
        ERRA=0; grep -q "Msg 51030," "$TMP/a.out" && ERRA=1
        ERRB=0; grep -q "Msg 51048," "$TMP/b.out" && ERRB=1
        STOCK=$(q "SELECT existencia FROM dbo.medicamento WHERE id_medicamento = $X4")
        DIF=$(q "SELECT difference FROM dbo.vw_conciliacion_inventario WHERE medicationId = $X4")
        if [ $((OKA + OKB)) -ne 1 ] || [ $((ERRA + ERRB)) -ne 1 ] || [ "$STOCK" != "0" ] || [ "$DIF" != "0" ]; then
            echo "FALLA ronda $ronda escenario 4: venta=$OKA ajuste=$OKB 51030=$ERRA 51048=$ERRB existencia=$STOCK diferencia=$DIF (se esperaba un exito, un rechazo, 0 y 0)"; volcar; RONDA_OK=0
        fi
    fi

    # ---- Escenario 5: fases de escritura que se traslapan sobre medicamentos distintos ---- xd
    HOLDER_CMD="retener_filas $X5 $Y5"
    A_CMD="sesion_venta ${TK}s5a '$(LINEA $X5 1)' 10.00"
    B_CMD="sesion_venta ${TK}s5b '$(LINEA $Y5 1)' 10.00"
    A_OK=$RE_RECIBO; B_OK=$RE_RECIBO; A_RECH=''; B_RECH=''
    lanzar
    if ! comunes "$ronda" 5; then RONDA_OK=0
    else
        OKS=$(( $(con_recibo "$TMP/a.out") + $(con_recibo "$TMP/b.out") ))
        SX=$(q "SELECT existencia FROM dbo.medicamento WHERE id_medicamento = $X5"); SY=$(q "SELECT existencia FROM dbo.medicamento WHERE id_medicamento = $Y5")
        DIF=$(q "SELECT SUM(ABS(difference)) FROM dbo.vw_conciliacion_inventario WHERE medicationId IN ($X5, $Y5)")
        if grep -qE "Msg 51010," "$TMP/a.out" "$TMP/b.out"; then
            echo "FALLA ronda $ronda escenario 5: una venta recibio 51010 (el CATCH mapea 1205 a 51010)"; volcar; RONDA_OK=0
        elif [ "$OKS" -ne 2 ] || [ "$SX" != "9" ] || [ "$SY" != "9" ] || [ "$DIF" != "0" ]; then
            echo "FALLA ronda $ronda escenario 5: exitos=$OKS existencias=$SX/$SY diferencia=$DIF (se esperaba 2, 9/9 y 0)"; volcar; RONDA_OK=0
        fi
    fi

    # Existencias nunca negativas en toda la corrida xd
    NEG=$(q "SELECT COUNT(*) FROM dbo.medicamento WHERE nombre LIKE N'${PREF}%' AND existencia < 0")
    if [ "$NEG" != "0" ]; then echo "FALLA ronda $ronda: hay existencias negativas"; RONDA_OK=0; fi

    if [ "$RONDA_OK" -eq 1 ]; then
        echo "OK  ronda $ronda: los cinco escenarios (ultima unidad, ordenes cruzados, mismo token, venta contra ajuste y escrituras traslapadas)"
    else
        FALLAS=$((FALLAS + 1))
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas en $RONDAS rondas"
    exit 1
fi
echo "TOTAL $RONDAS rondas OK, 0 FALLA"
