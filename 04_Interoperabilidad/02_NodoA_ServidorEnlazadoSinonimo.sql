/* PARTE B - ejecutar en el NODO A */
USE master;
GO
IF EXISTS (SELECT 1 FROM sys.servers WHERE name = N'NODO_B') EXEC sp_dropserver N'NODO_B', 'droplogins';
EXEC sp_addlinkedserver
     @server = N'NODO_B', @srvproduct = N'', @provider = N'MSOLEDBSQL',
     @datasrc = N'lpc:.\MSSQLSERVER02',                 -- <- Shared Memory local para probar (si usan otro PC/Docker como Nodo B, habilitar TCP/IP y poner su IP,puerto)
     @provstr = N'TrustServerCertificate=Yes;';        -- si falla el proveedor, probar MSOLEDBSQL19
/* Configuración de autenticación: login SQL remoto de solo lectura */
EXEC sp_addlinkedsrvlogin @rmtsrvname = N'NODO_B', @useself = N'False', @locallogin = NULL,
     @rmtuser = N'lg_enlace', @rmtpassword = N'Enlace#2026!';
GO
/* Validación de conectividad */
EXEC sp_testlinkedserver N'NODO_B';                     -- sin error = conexión OK
SELECT TOP 3 * FROM NODO_B.LogisticaDB.dbo.TarifasEnvio;
GO
USE ComercioElectronicoDB;
GO
/* Sinónimo: alias local de un objeto remoto */
IF OBJECT_ID('dbo.syn_TarifasEnvio', 'SN') IS NOT NULL DROP SYNONYM dbo.syn_TarifasEnvio;
CREATE SYNONYM dbo.syn_TarifasEnvio FOR NODO_B.LogisticaDB.dbo.TarifasEnvio;
GO
/* Uso: costo de envío estimado por pedido, usando datos de dos instancias */
SELECT TOP 10 o.PedidoID, d.Departamento, t.CostoEnvio, t.DiasEntrega, o.Total + t.CostoEnvio AS TotalConEnvio
FROM dbo.Pedidos o
JOIN dbo.Direcciones d ON d.DireccionID = o.DireccionID
JOIN dbo.syn_TarifasEnvio t ON t.Departamento = d.Departamento;
GO
/* POR QUÉ UN SINÓNIMO: el código y las vistas usan un nombre local estable (dbo.syn_TarifasEnvio).
   Si el servidor remoto, la base o el esquema cambian de nombre/ubicación, solo se recrea el sinónimo
   y no se modifica ningún procedimiento, vista ni consulta. También acorta el nombre de 4 partes
   y centraliza qué objetos remotos usa la base (se lista en sys.synonyms). */
