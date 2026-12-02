/* Database Mail + operador + procedimiento de alerta integrado al Job.
   NOTA: Database Mail requiere instancia Windows (o versión con soporte); verificar en la instancia del equipo.
   Gmail: usar contraseña de aplicación, no la contraseña normal. */
USE master;
GO
EXEC sp_configure 'show advanced options', 1; RECONFIGURE;
EXEC sp_configure 'Database Mail XPs', 1;     RECONFIGURE;
GO
EXEC msdb.dbo.sysmail_add_account_sp
     @account_name = N'CuentaComercio', @email_address = N'luisfoto87@gmail.com',
     @display_name = N'SQL Server - ComercioElectronicoDB',
     @mailserver_name = N'smtp.gmail.com', @port = 587, @enable_ssl = 1,
     @username = N'luisfoto87@gmail.com', @password = N'rzez jrde ugst ahaj'; 
EXEC msdb.dbo.sysmail_add_profile_sp @profile_name = N'PerfilComercio';
EXEC msdb.dbo.sysmail_add_profileaccount_sp @profile_name = N'PerfilComercio', @account_name = N'CuentaComercio', @sequence_number = 1;
EXEC msdb.dbo.sysmail_add_principalprofile_sp @profile_name = N'PerfilComercio', @principal_name = N'public', @is_default = 1;
GO
EXEC msdb.dbo.sp_add_operator @name = N'Admin_Comercio', @enabled = 1, @email_address = N'luisfoto87@gmail.com';
GO
/* Prueba de envío (solo verifica configuración) */
EXEC msdb.dbo.sp_send_dbmail @profile_name = N'PerfilComercio', @recipients = N'luisfoto87@gmail.com',
     @subject = N'Prueba Database Mail', @body = N'Configuración correcta.';
SELECT TOP 5 mailitem_id, sent_status, subject, sent_date FROM msdb.dbo.sysmail_allitems ORDER BY mailitem_id DESC;
SELECT TOP 5 * FROM msdb.dbo.sysmail_event_log ORDER BY log_id DESC;   -- diagnóstico si falla
GO
USE ComercioElectronicoDB;
GO
/* Proceso real: alerta de condición crítica (stock bajo). Lo ejecuta el paso 4 del Job. */
CREATE OR ALTER PROCEDURE dbo.sp_AlertaStockBajo @Umbral INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Productos WHERE Estado = 'Activo' AND Stock <= @Umbral) RETURN;
    DECLARE @cuerpo NVARCHAR(MAX) = N'Productos activos con stock <= ' + CAST(@Umbral AS NVARCHAR(10)) + N':' + CHAR(13) + CHAR(10);
    SELECT @cuerpo += N'- ' + SKU + N' | ' + Nombre + N' | Stock: ' + CAST(Stock AS NVARCHAR(10)) + CHAR(13) + CHAR(10)
    FROM dbo.Productos WHERE Estado = 'Activo' AND Stock <= @Umbral ORDER BY Stock;
    EXEC msdb.dbo.sp_send_dbmail @profile_name = N'PerfilComercio', @recipients = N'luisfoto87@gmail.com',
         @subject = N'ALERTA: stock bajo en ComercioElectronicoDB', @body = @cuerpo;
END;
GO
GRANT EXECUTE ON dbo.sp_AlertaStockBajo TO rol_auditor;
GO





SELECT TOP 3 mailitem_id, sent_status, subject FROM msdb.dbo.sysmail_allitems ORDER BY mailitem_id DESC;