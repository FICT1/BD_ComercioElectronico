/* Job con 4 steps, schedule diario, notificación por correo si falla.
   Requiere SQL Server Agent activo (Docker: MSSQL_AGENT_ENABLED=true).
   Para correo del Agent: SSMS > SQL Server Agent > Properties > Alert System > habilitar mail profile 'PerfilComercio'. */
USE msdb;
GO
IF EXISTS (SELECT 1 FROM dbo.sysjobs WHERE name = N'Job_Mantenimiento_Comercio')
    EXEC dbo.sp_delete_job @job_name = N'Job_Mantenimiento_Comercio';
GO
EXEC dbo.sp_add_job @job_name = N'Job_Mantenimiento_Comercio', @enabled = 1,
     @description = N'Respaldo, cancelación de pedidos vencidos, mantenimiento de índices y alerta de stock.',
     @notify_level_email = 2, @notify_email_operator_name = N'Admin_Comercio';   -- correo si FALLA

EXEC dbo.sp_add_jobstep @job_name = N'Job_Mantenimiento_Comercio', @step_id = 1, @step_name = N'Paso 1 - Respaldo completo',
     @subsystem = N'TSQL', @database_name = N'master',
     @command = N'BACKUP DATABASE ComercioElectronicoDB TO DISK = N''C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Backup\ComercioElectronicoDB_job.bak'' WITH INIT, CHECKSUM;',
     @on_success_action = 3, @on_fail_action = 2;

EXEC dbo.sp_add_jobstep @job_name = N'Job_Mantenimiento_Comercio', @step_id = 2, @step_name = N'Paso 2 - Cancelar pedidos vencidos',
     @subsystem = N'TSQL', @database_name = N'ComercioElectronicoDB',
     @command = N'EXEC dbo.sp_CancelarPedidosVencidos @Dias = 7;',
     @on_success_action = 3, @on_fail_action = 2;

EXEC dbo.sp_add_jobstep @job_name = N'Job_Mantenimiento_Comercio', @step_id = 3, @step_name = N'Paso 3 - Mantenimiento de índices y estadísticas',
     @subsystem = N'TSQL', @database_name = N'ComercioElectronicoDB',
     @command = N'ALTER INDEX ALL ON dbo.Pedidos REORGANIZE; ALTER INDEX ALL ON dbo.DetallePedido REORGANIZE; ALTER INDEX ALL ON dbo.Pagos REORGANIZE; EXEC sp_updatestats;',
     @on_success_action = 3, @on_fail_action = 2;

EXEC dbo.sp_add_jobstep @job_name = N'Job_Mantenimiento_Comercio', @step_id = 4, @step_name = N'Paso 4 - Alerta de stock bajo (Database Mail)',
     @subsystem = N'TSQL', @database_name = N'ComercioElectronicoDB',
     @command = N'EXEC dbo.sp_AlertaStockBajo @Umbral = 10;',
     @on_success_action = 1, @on_fail_action = 2;

EXEC dbo.sp_add_schedule @schedule_name = N'Diario_2AM', @freq_type = 4, @freq_interval = 1, @active_start_time = 020000;
EXEC dbo.sp_attach_schedule @job_name = N'Job_Mantenimiento_Comercio', @schedule_name = N'Diario_2AM';
EXEC dbo.sp_add_jobserver @job_name = N'Job_Mantenimiento_Comercio';
GO
/* Ejecución MANUAL */
EXEC dbo.sp_start_job @job_name = N'Job_Mantenimiento_Comercio';
WAITFOR DELAY '00:00:10';
/* Revisión de HISTORIAL */
SELECT j.name AS Job, h.step_id, h.step_name,
       msdb.dbo.agent_datetime(h.run_date, h.run_time) AS FechaHora,
       CASE h.run_status WHEN 0 THEN 'FALLÓ' WHEN 1 THEN 'OK' WHEN 2 THEN 'Reintento' WHEN 3 THEN 'Cancelado' END AS Estado,
       h.message
FROM dbo.sysjobhistory h JOIN dbo.sysjobs j ON j.job_id = h.job_id
WHERE j.name = N'Job_Mantenimiento_Comercio'
ORDER BY h.instance_id DESC;
/* Próxima ejecución programada */
SELECT j.name, s.name AS Schedule, js.next_run_date, js.next_run_time
FROM dbo.sysjobs j JOIN dbo.sysjobschedules js ON js.job_id = j.job_id JOIN dbo.sysschedules s ON s.schedule_id = js.schedule_id
WHERE j.name = N'Job_Mantenimiento_Comercio';
GO
