/* Extended Events: sesión básica sobre ComercioElectronicoDB */
IF EXISTS (SELECT 1 FROM sys.server_event_sessions WHERE name = 'xe_Comercio') DROP EVENT SESSION xe_Comercio ON SERVER;
GO
CREATE EVENT SESSION xe_Comercio ON SERVER
ADD EVENT sqlserver.sql_statement_completed (
    ACTION (sqlserver.sql_text, sqlserver.username, sqlserver.client_app_name)
    WHERE sqlserver.database_name = N'ComercioElectronicoDB' AND duration > 1000),
ADD EVENT sqlserver.rpc_completed (
    ACTION (sqlserver.sql_text, sqlserver.username)
    WHERE sqlserver.database_name = N'ComercioElectronicoDB'),
ADD EVENT sqlserver.error_reported (
    ACTION (sqlserver.sql_text, sqlserver.username)
    WHERE sqlserver.database_name = N'ComercioElectronicoDB' AND severity >= 11)
ADD TARGET package0.event_file (SET filename = N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Log\xe_Comercio.xel', max_file_size = 10)
WITH (MAX_DISPATCH_LATENCY = 5 SECONDS);
GO
ALTER EVENT SESSION xe_Comercio ON SERVER STATE = START;
GO
/* Actividad controlada */
USE ComercioElectronicoDB;
EXEC dbo.sp_ConsultarPedidos @Estado = 'Pendiente';
EXEC dbo.sp_TopProductos @Top = 10;
SELECT COUNT(*) FROM dbo.DetallePedido d JOIN dbo.Pedidos o ON o.PedidoID = d.PedidoID;
BEGIN TRY EXEC dbo.sp_RegistrarPago @PedidoID = 1, @Monto = 99999, @Metodo = 'Tarjeta'; END TRY BEGIN CATCH END CATCH;  -- genera error
GO
WAITFOR DELAY '00:00:06';
/* Análisis de resultados */
SELECT CAST(event_data AS XML).value('(event/@name)[1]', 'varchar(60)')                    AS Evento,
       CAST(event_data AS XML).value('(event/@timestamp)[1]', 'datetime2')                 AS FechaHora,
       CAST(event_data AS XML).value('(event/data[@name="duration"]/value)[1]', 'bigint')  AS Duracion_us,
       CAST(event_data AS XML).value('(event/data[@name="logical_reads"]/value)[1]', 'bigint') AS LecturasLogicas,
       CAST(event_data AS XML).value('(event/data[@name="message"]/value)[1]', 'nvarchar(400)') AS Mensaje,
       CAST(event_data AS XML).value('(event/action[@name="sql_text"]/value)[1]', 'nvarchar(300)') AS SQL
FROM sys.fn_xe_file_target_read_file(N'C:\Program Files\Microsoft SQL Server\MSSQL17.MSSQLSERVER02\MSSQL\Log\xe_Comercio*.xel', NULL, NULL, NULL)
ORDER BY 2 DESC;
/* Qué se obtuvo: sentencias/procedimientos ejecutados con duración y lecturas, usuario y aplicación, y el error 50033
   (monto excede saldo) con su mensaje. Sirve para encontrar consultas lentas y errores sin trazar toda la instancia. */
ALTER EVENT SESSION xe_Comercio ON SERVER STATE = STOP;
GO
