/* SESIÓN C (ventana 3): identificar bloqueador, bloqueada, causa y tipo de espera */
SELECT w.session_id        AS SesionBloqueada,
       w.blocking_session_id AS SesionBloqueadora,
       w.wait_type         AS TipoEspera,          -- LCK_M_X = espera de bloqueo exclusivo
       w.wait_duration_ms,
       tl.resource_type, tl.request_mode,
       DB_NAME(tl.resource_database_id) AS bd,
       tb.text             AS ConsultaBloqueada,
       tbl.text            AS UltimaConsultaBloqueador
FROM sys.dm_os_waiting_tasks w
JOIN sys.dm_tran_locks tl ON tl.lock_owner_address = w.resource_address
LEFT JOIN sys.dm_exec_requests r ON r.session_id = w.session_id
OUTER APPLY sys.dm_exec_sql_text(r.sql_handle) tb
LEFT JOIN sys.dm_exec_connections c ON c.session_id = w.blocking_session_id
OUTER APPLY sys.dm_exec_sql_text(c.most_recent_sql_handle) tbl
WHERE w.blocking_session_id IS NOT NULL;

SELECT s.session_id, s.status, s.open_transaction_count, s.last_request_start_time
FROM sys.dm_exec_sessions s WHERE s.session_id = (SELECT TOP 1 blocking_session_id FROM sys.dm_exec_requests WHERE blocking_session_id > 0);
/* CAUSA: la Sesión A tiene un UPDATE dentro de una transacción abierta (BEGIN TRAN sin COMMIT);
   mantiene bloqueo X sobre la fila del producto 1 y la Sesión B espera (LCK_M_X) hasta que A confirme o revierta.
   Solución: COMMIT/ROLLBACK en la Sesión A. No usar KILL sin explicar la causa. */
