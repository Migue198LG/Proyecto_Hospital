#!/usr/bin/env bash
# Prueba de concurrencia de la inasistencia automatica (D-91): el barrido y el registro de la llegada de la misma cita corren a la vez.
# Cualquiera de los dos ordenes es valido, pero nunca los dos efectos: o la llegada queda registrada y la cita sigue en estado 2 (el barrido no marca nada),
# o la cita pasa a estado 7 con una sola fila de bitacora y la llegada recibe 51013 (sin llegada registrada). xd
# Uso: bash espanol/DB/pruebas/prueba_concurrencia_inasistencia.sh <base_de_prueba> (lee ~/.hospital-dev/mssql.env y nunca imprime la contrasena) xd
# El nombre de la base es obligatorio y debe ser una COPIA de prueba: se rechazan Hospital, Hospital_tarea4 y HospRevLleg. xd
# Solo en una copia de prueba; deja sus filas de prueba en esa copia; nunca en la base que se presenta. La bitacora de estados es de solo insercion (RN-17):
# la prueba no desactiva disparadores ni borra filas; cada ronda usa un numero de corrida nuevo (prefijo PruebaIna). xd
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
RONDAS=4
FALLAS=0
GANA_LLEGADA=0
GANA_BARRIDO=0

for ronda in $(seq 1 "$RONDAS"); do
    RUN=$(( (RANDOM % 9000) + 1000 ))
    PREF="PruebaIna${RUN}"

    # Preparacion: doctor, consultorio, recepcionista, paciente con cuenta y una cita pagada que empezo hace entre 16 y 46 minutos (en la rejilla de 30 min) xd
    sql > "$TMP/setup.out" 2>&1 <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @run int = ${RUN};
IF EXISTS (SELECT 1 FROM dbo.empleado WHERE numero_empleado LIKE 'PRI-' + CAST(@run AS varchar(4)) + '-%')
    THROW 50001, N'La corrida ya existe', 1;
DECLARE @esp smallint = (SELECT id_especialidad FROM dbo.especialidad WHERE codigo_institucional = 'MGE');
DECLARE @room smallint, @doc int, @cta int, @pac int, @cita int, @lc int, @ev bigint, @rec int;
INSERT INTO dbo.consultorio (codigo, nombre) VALUES ('I' + CAST(@run AS varchar(4)) + '1', N'Consultorio concurrencia inasistencia');
SET @room = SCOPE_IDENTITY();
INSERT INTO dbo.empleado (numero_empleado, nombre, apellido_paterno, curp, fecha_contratacion)
VALUES ('PRI-' + CAST(@run AS varchar(4)) + '-1', N'Prueba', N'${PREF}D', 'PRUI' + CAST(@run AS char(4)) + '01HABCDEA0', '2020-01-01');
SET @doc = SCOPE_IDENTITY();
INSERT INTO dbo.doctor (id_doctor, cedula_profesional, id_especialidad, id_especialidad_identificador)
VALUES (@doc, 'PRI' + CAST(@run AS varchar(4)) + '1', @esp, @esp);
INSERT INTO dbo.cuenta_usuario (id_rol, identificador_institucional, hash_contrasena)
VALUES ((SELECT id_rol FROM dbo.rol WHERE codigo = 'receptionist'), 'REC-' + CAST(80000 + @run AS varchar(5)), 'x');
SET @rec = SCOPE_IDENTITY();
INSERT INTO dbo.cuenta_usuario (id_rol, correo_acceso, hash_contrasena) VALUES (1, 'ci' + CAST(@run AS varchar(4)) + '@prueba.local', 'x');
SET @cta = SCOPE_IDENTITY();
INSERT INTO dbo.paciente (id_cuenta_usuario, nombre, apellido_paterno, fecha_nacimiento, curp)
VALUES (@cta, N'Prueba', N'${PREF}P', '1990-01-01', 'PRUJ' + CAST(@run AS char(4)) + '01HABCDEA0');
SET @pac = SCOPE_IDENTITY();
DECLARE @ahora datetime2(3) = SYSUTCDATETIME();
DECLARE @tope datetime2(3) = DATEADD(minute, -16, @ahora);
DECLARE @ini datetime2(3) = DATEADD(minute, (DATEDIFF(minute, '2000-01-01', @tope) / 30) * 30, CAST('2000-01-01' AS datetime2(3)));
DECLARE @creacion datetime2(3) = DATEADD(day, -3, @ini);
DECLARE @precio decimal(12,2) = (SELECT precio_consulta FROM dbo.especialidad WHERE id_especialidad = @esp);
INSERT INTO dbo.cita (folio, id_paciente, id_doctor, id_especialidad, id_consultorio, id_turno, id_politica_cancelacion, id_estado_cita,
                      fecha_inicio, fecha_fin, precio, fecha_limite_pago, id_cuenta_agenda, fecha_creacion)
VALUES ('CIT-2027-' + RIGHT('000000' + CAST(NEXT VALUE FOR dbo.seq_folio_cita AS varchar(6)), 6), @pac, @doc, @esp, @room,
        (SELECT TOP (1) id_turno FROM dbo.turno WHERE codigo = 'morning'),
        (SELECT TOP (1) id_politica_cancelacion FROM dbo.politica_cancelacion ORDER BY fecha_vigencia_inicio DESC),
        2, @ini, DATEADD(minute, 120, @ini), @precio, DATEADD(hour, 8, @creacion), @cta, @creacion);
SET @cita = SCOPE_IDENTITY();
INSERT INTO dbo.linea_captura (id_cita, codigo_referencia, monto, fecha_emision, fecha_vencimiento, estado)
VALUES (@cita, '9' + RIGHT('0000000000000000000' + CAST(@cita AS varchar(19)), 19), @precio, @creacion, DATEADD(hour, 8, @creacion), 'paid');
SET @lc = SCOPE_IDENTITY();
INSERT INTO dbo.evento_proveedor_pago (id_linea_captura, clave_deduplicacion, carga_cruda, resultado_coincidencia, fecha_recepcion, fecha_verificacion)
VALUES (@lc, 'pri-' + CAST(NEWID() AS varchar(36)), N'{}', 'matched', @creacion, @creacion);
SET @ev = SCOPE_IDENTITY();
INSERT INTO dbo.pago_en_linea (id_linea_captura, id_evento_proveedor_pago, id_transaccion_proveedor, monto, fecha_pago_proveedor, fecha_verificacion)
VALUES (@lc, @ev, 'PRI-' + CAST(NEWID() AS varchar(36)), @precio, @creacion, @creacion);
SQL
    if [ $? -ne 0 ] || grep -qE "Msg [0-9]+,|Sqlcmd: Error" "$TMP/setup.out"; then
        echo "FALLA ronda $ronda: la preparacion fallo"; sed 's/^/  /' "$TMP/setup.out"; FALLAS=$((FALLAS + 1)); continue
    fi

    # Barrera comun: hora del servidor mas 5 s, calculada una vez, para que ambas sesiones arranquen juntas xd
    BARRERA=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CONVERT(varchar(12), DATEADD(second, 5, GETDATE()), 114)" | head -1 | tr -d '\r')
    # Barrido: referencia real (ya pasaron mas de 15 minutos del inicio), acotado al paciente de la ronda xd
    barrer() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @p int = (SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}P'), @m int;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_marcar_inasistencias @fecha_referencia = NULL, @id_paciente = @p, @marcadas = @m OUTPUT;
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
PRINT 'MARCADAS ' + CAST(@m AS varchar(5));
SQL
    }
    # Llegada: referencia fija diez minutos despues del inicio (dentro de la ventana), como si recepcion la hubiera registrado a tiempo xd
    llegar() {
        sql <<SQL
SET NOCOUNT ON;
SET QUOTED_IDENTIFIER ON;
DECLARE @p int = (SELECT id_paciente FROM dbo.paciente WHERE apellido_paterno = N'${PREF}P');
DECLARE @c int = (SELECT c.id_cita FROM dbo.cita AS c WHERE c.id_paciente = @p);
DECLARE @rec int = (SELECT id_cuenta_usuario FROM dbo.cuenta_usuario WHERE identificador_institucional = 'REC-' + CAST(80000 + ${RUN} AS varchar(5)));
DECLARE @ref datetime2(3) = (SELECT DATEADD(minute, 10, c.fecha_inicio) FROM dbo.cita AS c WHERE c.id_cita = @c);
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
ELSE PRINT 'BARRERA PERDIDA';
WAITFOR DELAY '00:00:00.300';
PRINT 'T0 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
EXEC dbo.usp_registrar_llegada_con_referencia @id_cita = @c, @tipo_documento = 'ine', @id_cuenta_recepcion = @rec, @fecha_referencia = @ref;
PRINT 'T1 ' + CONVERT(varchar(30), SYSUTCDATETIME(), 121);
SQL
    }
    # Tercera sesion: toma el candado agenda_citas en la barrera y lo suelta 1.5 s despues; las otras dos esperan el mismo candado dentro del procedimiento xd
    retener() {
        sql <<SQL
SET NOCOUNT ON;
IF CAST(GETDATE() AS time(3)) < CAST('${BARRERA}' AS time(3)) WAITFOR TIME '${BARRERA}';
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
    ( barrer > "$TMP/a.out" 2>&1; echo $? > "$TMP/a.rc" ) &
    ( llegar > "$TMP/b.out" 2>&1; echo $? > "$TMP/b.rc" ) &
    wait

    if grep -q "BARRERA PERDIDA" "$TMP/a.out" "$TMP/b.out" "$TMP/h.out"; then
        echo "FALLA ronda $ronda: una sesion llego tarde a la barrera"; FALLAS=$((FALLAS + 1)); continue
    fi
    RA=$(cat "$TMP/a.rc"); RB=$(cat "$TMP/b.rc")
    # Errores de cada sesion: los numeros de "Msg N," y los de "Sqlcmd: Error" (conexion, tiempo agotado), que sqlcmd no numera como Msg xd
    errores() { { grep -oE "^Msg [0-9]+" "$1" | awk '{print $2}'; grep -q "Sqlcmd: Error" "$1" && echo SQLCMD; } | sort | tr '\n' ' ' | sed 's/ $//'; }
    EA=$(errores "$TMP/a.out"); EB=$(errores "$TMP/b.out"); EH=$(errores "$TMP/h.out")
    marca() { grep "^$2 " "$1" | head -1 | awk '{split($3, t, ":"); printf "%.7f", t[1]*3600 + t[2]*60 + t[3]}'; }
    A0=$(marca "$TMP/a.out" T0); B0=$(marca "$TMP/b.out" T0); H0=$(marca "$TMP/h.out" H0); H1=$(marca "$TMP/h.out" H1)
    [ -n "$A0" ] && [ -n "$B0" ] || { echo "FALLA ronda $ronda: faltan las marcas de tiempo de arranque"; FALLAS=$((FALLAS + 1)); continue; }
    if [ "$(cat "$TMP/h.rc")" -ne 0 ] || [ -z "$H0" ] || [ -z "$H1" ] || [ -n "$EH" ]; then
        echo "FALLA ronda $ronda: la sesion que retiene el candado fallo"; sed 's/^/  H: /' "$TMP/h.out"; FALLAS=$((FALLAS + 1)); continue
    fi

    MARCADAS=$(grep "^MARCADAS " "$TMP/a.out" | head -1 | awk '{print $2}')
    LLEGADA_OK=0
    grep -q "^T1 " "$TMP/b.out" && [ "$RB" -eq 0 ] && LLEGADA_OK=1
    LLEGADA_51013=0
    grep -q "Msg 51013," "$TMP/b.out" && [ "$RB" -ne 0 ] && LLEGADA_51013=1
    RES=$(sql -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST((SELECT c.id_estado_cita FROM dbo.cita c JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P') AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.llegada l JOIN dbo.cita c ON c.id_cita = l.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P') AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.bitacora_estado_cita b JOIN dbo.cita c ON c.id_cita = b.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P' AND b.id_estado_cita_anterior = 2 AND b.id_estado_cita_nuevo = 7) AS varchar(5)) + ' ' + CAST((SELECT COUNT(*) FROM dbo.solicitud_reembolso r JOIN dbo.cita c ON c.id_cita = r.id_cita JOIN dbo.paciente p ON p.id_paciente = c.id_paciente WHERE p.apellido_paterno = N'${PREF}P') AS varchar(5))" | head -1 | tr -d '\r')
    ESTADO=$(echo "$RES" | awk '{print $1}'); LLEGADAS=$(echo "$RES" | awk '{print $2}'); BITACORA=$(echo "$RES" | awk '{print $3}'); REEMBOLSOS=$(echo "$RES" | awk '{print $4}')

    if grep -qE "Msg 1205," "$TMP/a.out" "$TMP/b.out"; then
        echo "FALLA ronda $ronda: interbloqueo (1205)"; FALLAS=$((FALLAS + 1))
    elif [ "$RA" -ne 0 ] || [ -z "$MARCADAS" ] || [ -n "$EA" ]; then
        echo "FALLA ronda $ronda: el barrido debia terminar sin ningun error (rc=$RA errores='$EA')"; sed 's/^/  A: /' "$TMP/a.out"; FALLAS=$((FALLAS + 1))
    elif [ "$REEMBOLSOS" != "0" ]; then
        echo "FALLA ronda $ronda: la inasistencia no crea reembolsos (hay $REEMBOLSOS)"; FALLAS=$((FALLAS + 1))
    elif [ "$LLEGADA_OK" -eq 1 ] && [ -n "$EB" ]; then
        echo "FALLA ronda $ronda: la llegada tuvo exito pero dejo errores ('$EB')"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif [ "$LLEGADA_51013" -eq 1 ] && [ "$EB" != "51013" ]; then
        echo "FALLA ronda $ronda: la llegada rechazada debia dar exactamente 51013 (errores='$EB')"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    elif [ "$LLEGADA_OK" -eq 1 ]; then
        # Gano la llegada: el barrido ya no encontro la cita sin llegada xd
        if [ "$ESTADO" = "2" ] && [ "$LLEGADAS" = "1" ] && [ "$BITACORA" = "0" ] && [ "$MARCADAS" = "0" ]; then
            GANA_LLEGADA=$((GANA_LLEGADA + 1)); echo "OK  ronda $ronda: gano la llegada (estado 2, una llegada, barrido sin marcar)"
        else
            echo "FALLA ronda $ronda: gano la llegada pero estado=$ESTADO llegadas=$LLEGADAS bitacora=$BITACORA marcadas=$MARCADAS"; FALLAS=$((FALLAS + 1))
        fi
    elif [ "$LLEGADA_51013" -eq 1 ]; then
        # Gano el barrido: la cita ya era de estado 7 y la llegada se rechazo con 51013, sin dejar llegada xd
        if [ "$ESTADO" = "7" ] && [ "$LLEGADAS" = "0" ] && [ "$BITACORA" = "1" ] && [ "$MARCADAS" = "1" ]; then
            GANA_BARRIDO=$((GANA_BARRIDO + 1)); echo "OK  ronda $ronda: gano el barrido (estado 7, una bitacora, llegada rechazada con 51013)"
        else
            echo "FALLA ronda $ronda: gano el barrido pero estado=$ESTADO llegadas=$LLEGADAS bitacora=$BITACORA marcadas=$MARCADAS"; FALLAS=$((FALLAS + 1))
        fi
    else
        echo "FALLA ronda $ronda: la llegada no tuvo exito ni dio 51013 (RB=$RB)"; sed 's/^/  B: /' "$TMP/b.out"; FALLAS=$((FALLAS + 1))
    fi
    if ! awk -v h0="$H0" -v h1="$H1" -v a0="$A0" -v b0="$B0" 'BEGIN { exit !(h0 < a0 && h0 < b0 && a0 < h1 && b0 < h1) }'; then
        echo "FALLA ronda $ronda: las dos sesiones no esperaron juntas el candado (H0=$H0 A0=$A0 B0=$B0 H1=$H1), la ronda no probo concurrencia"; FALLAS=$((FALLAS + 1))
    fi
done

if [ "$FALLAS" -ne 0 ]; then
    echo "FALLA: $FALLAS fallas en $RONDAS rondas"
    exit 1
fi
echo "TOTAL $RONDAS rondas OK, 0 FALLA (gano la llegada $GANA_LLEGADA veces, gano el barrido $GANA_BARRIDO)"
