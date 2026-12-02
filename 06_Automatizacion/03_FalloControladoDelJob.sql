/* Diagnóstico de fallo: error controlado en el Paso 2 */
USE msdb;
GO
-- 1) Provocar error (nombre de procedimiento mal escrito)
EXEC dbo.sp_update_jobstep @job_name = N'Job_Mantenimiento_Comercio', @step_id = 2,
     @command = N'EXEC dbo.sp_CancelarPedidosVencidoss @Dias = 7;';
EXEC dbo.sp_start_job @job_name = N'Job_Mantenimiento_Comercio';
WAITFOR DELAY '00:00:10';
GO
-- 2) Diagnóstico con Job History: step afectado, fecha/hora, mensaje y causa
SELECT TOP 5 h.step_id AS StepAfectado, h.step_name,
       msdb.dbo.agent_datetime(h.run_date, h.run_time) AS FechaHora,
       h.sql_message_id, h.sql_severity, h.message AS MensajeError
FROM dbo.sysjobhistory h JOIN dbo.sysjobs j ON j.job_id = h.job_id
WHERE j.name = N'Job_Mantenimiento_Comercio' AND h.run_status = 0
ORDER BY h.instance_id DESC;
-- CAUSA esperada: "Could not find stored procedure 'dbo.sp_CancelarPedidosVencidoss'" (error 2812) -> typo en el comando del Step 2.
GO
-- 3) Corrección y ejecución exitosa
EXEC dbo.sp_update_jobstep @job_name = N'Job_Mantenimiento_Comercio', @step_id = 2,
     @command = N'EXEC dbo.sp_CancelarPedidosVencidos @Dias = 7;';
EXEC dbo.sp_start_job @job_name = N'Job_Mantenimiento_Comercio';
WAITFOR DELAY '00:00:10';
SELECT TOP 8 h.step_id, h.step_name, CASE h.run_status WHEN 1 THEN 'OK' ELSE 'FALLÓ' END AS Estado, h.message
FROM dbo.sysjobhistory h JOIN dbo.sysjobs j ON j.job_id = h.job_id
WHERE j.name = N'Job_Mantenimiento_Comercio' ORDER BY h.instance_id DESC;
-- Con notify_level_email = 2 el operador recibe correo en el paso (1); revisar msdb.dbo.sysmail_allitems.
GO
