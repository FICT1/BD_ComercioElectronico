/* Respaldo y recuperación.
   ESTRATEGIA: Full semanal + Diferencial diario + Log cada hora (RPO <= 1 h), modelo FULL.
   Ruta Windows (MSSQLSERVER02): C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\ */
USE master;
GO
/* 1) Respaldo completo + diferencial */
BACKUP DATABASE ComercioElectronicoDB
  TO DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\ComercioElectronicoDB_full.bak'
  WITH INIT, CHECKSUM, STATS = 10, NAME = N'ComercioElectronicoDB v1.0 FULL';
GO
BACKUP DATABASE ComercioElectronicoDB
  TO DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\ComercioElectronicoDB_diff.bak'
  WITH DIFFERENTIAL, INIT, CHECKSUM, NAME = N'ComercioElectronicoDB DIFF';
GO
RESTORE VERIFYONLY FROM DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\ComercioElectronicoDB_full.bak' WITH CHECKSUM;
GO
/* 2) Evidencia ANTES */
SELECT 'ANTES' AS Momento, COUNT(*) AS Pagos, SUM(Monto) AS MontoTotal FROM ComercioElectronicoDB.dbo.Pagos;
GO
/* 3) Simular pérdida de información (borrado accidental) */
DELETE FROM ComercioElectronicoDB.dbo.Pagos WHERE PedidoID <= 100;
UPDATE ComercioElectronicoDB.dbo.Productos SET Precio = Costo;     -- modificación errónea
SELECT 'TRAS PÉRDIDA' AS Momento, COUNT(*) AS Pagos, SUM(Monto) AS MontoTotal FROM ComercioElectronicoDB.dbo.Pagos;
GO
/* 4) Restauración (Full + Diferencial) */
ALTER DATABASE ComercioElectronicoDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
RESTORE DATABASE ComercioElectronicoDB
  FROM DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\ComercioElectronicoDB_full.bak' WITH REPLACE, NORECOVERY;
RESTORE DATABASE ComercioElectronicoDB
  FROM DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\ComercioElectronicoDB_diff.bak' WITH RECOVERY;
ALTER DATABASE ComercioElectronicoDB SET MULTI_USER;
GO
/* 5) Verificación: debe coincidir con ANTES */
SELECT 'DESPUÉS' AS Momento, COUNT(*) AS Pagos, SUM(Monto) AS MontoTotal FROM ComercioElectronicoDB.dbo.Pagos;
SELECT TOP 3 ProductoID, Precio, Costo FROM ComercioElectronicoDB.dbo.Productos;   -- Precio > Costo restaurado
GO
