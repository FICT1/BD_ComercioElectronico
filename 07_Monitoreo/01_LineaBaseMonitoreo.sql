/* Monitoreo: capturar comportamiento NORMAL antes de optimizar. Guardar resultados como evidencia. */
USE ComercioElectronicoDB;
GO
-- Sesiones activas
SELECT session_id, login_name, host_name, program_name, status, cpu_time, reads, writes, last_request_start_time
FROM sys.dm_exec_sessions WHERE is_user_process = 1;
-- Solicitudes en ejecución y duración
SELECT r.session_id, r.status, r.command, r.start_time, r.total_elapsed_time AS ms, r.wait_type, r.blocking_session_id,
       r.logical_reads, DB_NAME(r.database_id) AS bd, t.text AS sql_text
FROM sys.dm_exec_requests r CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.session_id <> @@SPID AND r.session_id > 50;
-- Consultas más costosas (duración / lecturas)
SELECT TOP 10 qs.execution_count, qs.total_elapsed_time / qs.execution_count / 1000 AS avg_ms,
       qs.total_logical_reads / qs.execution_count AS avg_lecturas, SUBSTRING(t.text, 1, 200) AS consulta
FROM sys.dm_exec_query_stats qs CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) t
ORDER BY qs.total_elapsed_time DESC;
-- I/O por archivo
SELECT DB_NAME(vfs.database_id) AS bd, mf.physical_name, vfs.num_of_reads, vfs.num_of_writes,
       vfs.io_stall_read_ms, vfs.io_stall_write_ms
FROM sys.dm_io_virtual_file_stats(DB_ID(), NULL) vfs JOIN sys.master_files mf ON mf.database_id = vfs.database_id AND mf.file_id = vfs.file_id;
-- Bloqueos actuales
SELECT resource_type, request_mode, request_status, request_session_id FROM sys.dm_tran_locks WHERE resource_database_id = DB_ID();
-- Esperas de la instancia (top, sin esperas benignas)
SELECT TOP 10 wait_type, waiting_tasks_count, wait_time_ms FROM sys.dm_os_wait_stats
WHERE wait_type NOT LIKE 'SLEEP%' AND wait_type NOT IN ('LAZYWRITER_SLEEP','XE_TIMER_EVENT','REQUEST_FOR_DEADLOCK_SEARCH','SQLTRACE_INCREMENTAL_FLUSH_SLEEP','BROKER_TO_FLUSH','CLR_AUTO_EVENT','DIRTY_PAGE_POLL','HADR_FILESTREAM_IOMGR_IOCOMPLETION','LOGMGR_QUEUE','CHECKPOINT_QUEUE','XE_DISPATCHER_WAIT')
ORDER BY wait_time_ms DESC;
-- Contadores generales
SELECT counter_name, cntr_value FROM sys.dm_os_performance_counters
WHERE counter_name IN ('Batch Requests/sec','User Connections','Page life expectancy','Buffer cache hit ratio');
GO
