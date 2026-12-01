-- ADVERTENCIA: este script BORRA la base de datos Hospital con todos sus datos. xd
-- Es opcional, solo para una base de demostración desechable, y nunca forma parte del script único. xd
-- Ejecútelo manualmente antes de 001_tablas.sql cuando quiera empezar desde cero. xd
-- Reactiva la ejecución por si una corrida anterior del script único se detuvo con NOEXEC. xd
SET NOEXEC OFF;
GO
USE master;
GO
SET NOCOUNT ON;
IF DB_ID(N'Hospital') IS NOT NULL
BEGIN
    -- Expulsa las conexiones abiertas y elimina la base. xd
    ALTER DATABASE Hospital SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Hospital;
    PRINT N'La base de datos Hospital se eliminó.';
END
ELSE
BEGIN
    PRINT N'No había ninguna base de datos Hospital que eliminar.';
END
GO
