/*
  003_funciones.sql xd
  Funciones de la base Hospital: reglas de tiempo, nombres, edad, reembolso, horarios del doctor y total de venta xd
  Se puede volver a correr: todo se crea con CREATE OR ALTER xd
  Ninguna funcion lee el reloj; las vistas y los procedimientos pasan la referencia xd
  Hora local del hospital = UTC menos 6 horas fijas, igual que app/server/time.ts xd
*/
USE Hospital;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Se borran primero las funciones con SCHEMABINDING que dependen de las auxiliares, para poder volver a correr el archivo (error 3729) xd
DROP FUNCTION IF EXISTS dbo.fn_bloque_para_inicio, dbo.fn_limite_tres_meses, dbo.fn_nombre_doctor;
GO

-- Hora local a partir de un instante UTC; unico lugar donde se resta el desfase xd
CREATE OR ALTER FUNCTION dbo.fn_hora_local (@utc datetime2(3))
RETURNS datetime2(3)
WITH SCHEMABINDING
AS
BEGIN
    RETURN DATEADD(hour, -6, @utc);
END;
GO

-- Instante UTC a partir de una hora local; unico lugar donde se suma el desfase xd
CREATE OR ALTER FUNCTION dbo.fn_utc_desde_local (@local datetime2(3))
RETURNS datetime2(3)
WITH SCHEMABINDING
AS
BEGIN
    RETURN DATEADD(hour, 6, @local);
END;
GO

-- Dia de la semana ISO (1 = lunes), independiente de DATEFIRST xd
CREATE OR ALTER FUNCTION dbo.fn_dia_semana_iso (@fecha date)
RETURNS tinyint
WITH SCHEMABINDING
AS
BEGIN
    -- 1900-01-01 fue lunes xd
    RETURN CAST(DATEDIFF(day, CONVERT(date, '19000101', 112), @fecha) % 7 + 1 AS tinyint);
END;
GO

-- Limite de tres meses (D-74): instante UTC de la medianoche local del dia siguiente al ultimo dia agendable xd
-- Un inicio es demasiado lejano cuando inicio_utc >= esta funcion xd
CREATE OR ALTER FUNCTION dbo.fn_limite_tres_meses (@referencia_utc datetime2(3))
RETURNS datetime2(3)
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @ultimo_dia date = DATEADD(month, 3, CAST(dbo.fn_hora_local(@referencia_utc) AS date));
    RETURN dbo.fn_utc_desde_local(CAST(DATEADD(day, 1, @ultimo_dia) AS datetime2(3)));
END;
GO

-- Titulo del personal segun el sexo de la CURP (posicion 11); el empleado no tiene columna de genero xd
CREATE OR ALTER FUNCTION dbo.fn_titulo_personal (@curp char(18))
RETURNS varchar(6)
WITH SCHEMABINDING
AS
BEGIN
    RETURN CASE SUBSTRING(@curp, 11, 1) WHEN 'H' THEN 'Dr.' WHEN 'M' THEN 'Dra.' ELSE 'Dr(a).' END;
END;
GO

-- Nombre completo del doctor con su titulo xd
CREATE OR ALTER FUNCTION dbo.fn_nombre_doctor (@id_doctor int)
RETURNS nvarchar(200)
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @nombre nvarchar(200);
    SELECT @nombre = dbo.fn_titulo_personal(e.curp) + N' ' + e.nombre + N' ' + e.apellido_paterno + ISNULL(N' ' + e.apellido_materno, N'')
    FROM dbo.empleado AS e
    WHERE e.id_empleado = @id_doctor;
    RETURN @nombre;
END;
GO

-- Anios cumplidos a la fecha de referencia; quien nacio un 29 de febrero cumple el 1 de marzo en anios no bisiestos xd
CREATE OR ALTER FUNCTION dbo.fn_edad_paciente (@fecha_nacimiento date, @fecha_referencia date)
RETURNS int
WITH SCHEMABINDING
AS
BEGIN
    RETURN DATEDIFF(year, @fecha_nacimiento, @fecha_referencia)
        - CASE WHEN MONTH(@fecha_referencia) * 100 + DAY(@fecha_referencia) < MONTH(@fecha_nacimiento) * 100 + DAY(@fecha_nacimiento) THEN 1 ELSE 0 END;
END;
GO

-- Porcentaje de reembolso segun las horas que faltan para la cita y la politica indicada xd
CREATE OR ALTER FUNCTION dbo.fn_porcentaje_reembolso (@fecha_cancelacion datetime2(3), @fecha_inicio datetime2(3), @id_politica_cancelacion smallint)
RETURNS decimal(5,2)
WITH SCHEMABINDING
AS
BEGIN
    -- Se compara en milisegundos, sin redondear las horas xd
    DECLARE @ms bigint = DATEDIFF_BIG(millisecond, @fecha_cancelacion, @fecha_inicio);
    DECLARE @porcentaje decimal(5,2);
    SELECT @porcentaje = CASE
            -- Una fecha faltante da NULL, igual que una politica faltante xd
            WHEN @fecha_cancelacion IS NULL OR @fecha_inicio IS NULL THEN CAST(NULL AS decimal(5,2))
            WHEN @fecha_cancelacion >= @fecha_inicio THEN CAST(0.00 AS decimal(5,2))
            WHEN @ms >= CAST(p.horas_min_reembolso_total AS bigint) * 3600000 THEN p.porcentaje_reembolso_total
            WHEN @ms >= CAST(p.horas_min_reembolso_parcial AS bigint) * 3600000 THEN p.porcentaje_reembolso_parcial
            ELSE p.porcentaje_reembolso_tardio
        END
    FROM dbo.politica_cancelacion AS p
    WHERE p.id_politica_cancelacion = @id_politica_cancelacion;
    RETURN @porcentaje;
END;
GO

-- Bloque, consultorio y turno que permiten una cita de 120 minutos con ese inicio; compartida por la agenda y los horarios xd
-- No revisa la rejilla ni los estados activos del doctor y la especialidad; eso lo hace quien la usa xd
CREATE OR ALTER FUNCTION dbo.fn_bloque_para_inicio (@id_doctor int, @inicio_utc datetime2(3))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
(
    SELECT TOP (1) b.id_bloque_horario, b.id_consultorio, t.id_turno
    FROM (SELECT CAST(dbo.fn_hora_local(@inicio_utc) AS date) AS fecha_local,
                 CAST(dbo.fn_hora_local(@inicio_utc) AS time(0)) AS hora_local,
                 dbo.fn_hora_local(@inicio_utc) AS inicio_local,
                 DATEADD(minute, 120, dbo.fn_hora_local(@inicio_utc)) AS fin_local) AS x
    JOIN dbo.bloque_horario AS b
        ON b.id_doctor = @id_doctor
       AND b.dia_semana = dbo.fn_dia_semana_iso(x.fecha_local)
       AND b.fecha_vigencia_inicio <= x.fecha_local
       AND x.fecha_local <= ISNULL(b.fecha_vigencia_fin, '99991231')
       AND x.inicio_local >= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_inicio), CAST(x.fecha_local AS datetime2(3)))
       AND x.fin_local <= DATEADD(second, DATEDIFF(second, '00:00:00', b.hora_fin), CAST(x.fecha_local AS datetime2(3)))
       -- Consultas seguidas desde el inicio del bloque (D-127, 043): solo inicios a 0, 120, 240... minutos de su hora de inicio xd
       AND DATEDIFF(second, b.hora_inicio, x.hora_local) % 7200 = 0
    JOIN dbo.consultorio AS c
        ON c.id_consultorio = b.id_consultorio AND c.activo = 1
    JOIN dbo.turno AS t
        ON t.permite_consultas = 1 AND t.cruza_medianoche = 0
       AND x.inicio_local >= DATEADD(second, DATEDIFF(second, '00:00:00', t.hora_inicio), CAST(x.fecha_local AS datetime2(3)))
       AND x.fin_local <= DATEADD(second, DATEDIFF(second, '00:00:00', t.hora_fin), CAST(x.fecha_local AS datetime2(3)))
    WHERE NOT EXISTS (SELECT 1 FROM dbo.indisponibilidad_doctor AS i
                      WHERE i.id_doctor = @id_doctor AND i.fecha_inicio <= x.fecha_local AND x.fecha_local <= i.fecha_fin)
    ORDER BY b.id_bloque_horario, t.id_turno
);
GO

-- Horarios libres de un doctor en la rejilla local de 30 minutos entre dos instantes UTC xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_doctor (@id_doctor int, @desde_utc datetime2(3), @hasta_utc datetime2(3), @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    WITH d AS (SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) AS v(n)),
    numeros AS (
        SELECT d1.n + 10 * d2.n + 100 * d3.n + 1000 * d4.n AS i
        FROM d AS d1 CROSS JOIN d AS d2 CROSS JOIN d AS d3 CROSS JOIN d AS d4
    ),
    base AS (
        -- Primer punto de la rejilla de 30 minutos igual o posterior al mayor entre desde y referencia + 48 h, para que el tope cubra toda la ventana reservable (2000-01-01 esta en la rejilla) xd
        SELECT (DATEDIFF_BIG(millisecond, '20000101',
                    CASE WHEN @desde_utc > DATEADD(hour, 48, @referencia_utc) THEN @desde_utc ELSE DATEADD(hour, 48, @referencia_utc) END)
                + 1799999) / 1800000 AS ranura0
    ),
    candidatos AS (
        SELECT CAST(DATEADD(minute, CAST((b.ranura0 + n.i) * 30 AS int), CAST('20000101' AS datetime2(3))) AS datetime2(3)) AS inicio
        FROM base AS b CROSS JOIN numeros AS n
        WHERE n.i < 4800
    )
    SELECT s.inicio AS fecha_inicio,
           DATEADD(minute, 120, s.inicio) AS fecha_fin,
           bl.id_consultorio,
           bl.id_bloque_horario
    FROM candidatos AS s
    JOIN dbo.doctor AS doc ON doc.id_doctor = @id_doctor AND doc.activo = 1
    JOIN dbo.empleado AS emp ON emp.id_empleado = doc.id_doctor AND emp.activo = 1
    JOIN dbo.especialidad AS esp ON esp.id_especialidad = doc.id_especialidad AND esp.activo = 1
    CROSS APPLY dbo.fn_bloque_para_inicio(@id_doctor, s.inicio) AS bl
    WHERE s.inicio >= @desde_utc
      AND s.inicio < @hasta_utc
      AND s.inicio >= DATEADD(hour, 48, @referencia_utc)
      AND s.inicio < dbo.fn_limite_tres_meses(@referencia_utc)
      AND NOT EXISTS (
          SELECT 1 FROM dbo.cita AS c
          WHERE (c.id_doctor = @id_doctor OR c.id_consultorio = bl.id_consultorio)
            AND (c.id_estado_cita = 2 OR (c.id_estado_cita = 1 AND c.fecha_limite_pago >= @referencia_utc))
            AND c.fecha_inicio < DATEADD(minute, 120, s.inicio)
            AND c.fecha_fin > s.inicio)
);
GO

-- Total de una venta: suma de cantidad por precio unitario de sus lineas xd
CREATE OR ALTER FUNCTION dbo.fn_total_venta (@id_venta int)
RETURNS decimal(12,2)
WITH SCHEMABINDING
AS
BEGIN
    DECLARE @total decimal(12,2);
    SELECT @total = ISNULL(SUM(CAST(lv.cantidad AS decimal(12,2)) * lv.precio_unitario), 0)
    FROM dbo.linea_venta AS lv
    WHERE lv.id_venta = @id_venta;
    RETURN ISNULL(@total, 0);
END;
GO

-- Ajuste de lienzo ACC-01 (D-86): horarios libres de todos los doctores activos de una especialidad activa xd
-- No devuelve datos del paciente ni filtra por edad; el agendamiento aplica D-69 xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_especialidad (@id_especialidad smallint, @desde_utc datetime2(3), @hasta_utc datetime2(3), @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT h.fecha_inicio AS fecha_inicio,
           h.fecha_fin AS fecha_fin,
           doc.id_doctor AS id_doctor,
           dbo.fn_nombre_doctor(doc.id_doctor) AS doctor
    FROM dbo.especialidad AS esp
    JOIN dbo.doctor AS doc ON doc.id_especialidad = esp.id_especialidad AND doc.activo = 1
    JOIN dbo.empleado AS emp ON emp.id_empleado = doc.id_doctor AND emp.activo = 1
    CROSS APPLY dbo.fn_horarios_doctor(doc.id_doctor, @desde_utc, @hasta_utc, @referencia_utc) AS h
    WHERE esp.id_especialidad = @id_especialidad AND esp.activo = 1
);
GO

-- Ajuste de lienzo PAC-09: fecha local del primer inicio libre del doctor desde 48 horas despues de la referencia hasta el limite de tres meses; NULL si no hay xd
CREATE OR ALTER FUNCTION dbo.fn_proxima_fecha_doctor (@id_doctor int, @referencia_utc datetime2(3))
RETURNS date
AS
BEGIN
    DECLARE @fecha date;
    SELECT TOP (1) @fecha = CAST(dbo.fn_hora_local(h.fecha_inicio) AS date)
    FROM dbo.fn_horarios_doctor(@id_doctor, DATEADD(hour, 48, @referencia_utc), dbo.fn_limite_tres_meses(@referencia_utc), @referencia_utc) AS h
    ORDER BY h.fecha_inicio;
    RETURN @fecha;
END;
GO

-- Ajuste de lienzo PAC-09: por cada dia local del rango con al menos un inicio libre, cuantos inicios libres hay xd
CREATE OR ALTER FUNCTION dbo.fn_horarios_por_dia (@id_doctor int, @desde date, @hasta date, @referencia_utc datetime2(3))
RETURNS TABLE
AS
RETURN
(
    SELECT CAST(dbo.fn_hora_local(h.fecha_inicio) AS date) AS fecha_local,
           COUNT(*) AS horarios_libres
    FROM dbo.fn_horarios_doctor(
             @id_doctor,
             dbo.fn_utc_desde_local(CAST(@desde AS datetime2(3))),
             dbo.fn_utc_desde_local(CAST(DATEADD(day, 1, @hasta) AS datetime2(3))),
             @referencia_utc) AS h
    GROUP BY CAST(dbo.fn_hora_local(h.fecha_inicio) AS date)
);
GO
