/* Optimización basada en evidencia.
   Consulta objetivo: ventas por producto en un rango de fechas y estado (reporte de más vendidos).
   Para que la mejora sea medible se usa una copia ampliada (Opt_Ventas, ~400k filas) fuera de las tablas principales. */
USE ComercioElectronicoDB;
GO
IF OBJECT_ID('dbo.Opt_Ventas') IS NOT NULL DROP TABLE dbo.Opt_Ventas;
SELECT o.PedidoID + (r.value - 1) * 1000 AS PedidoID, o.ClienteID,
       DATEADD(DAY, -(r.value % 400), o.FechaPedido) AS FechaPedido, o.Estado,
       d.ProductoID, d.Cantidad, d.Subtotal
INTO dbo.Opt_Ventas
FROM dbo.Pedidos o JOIN dbo.DetallePedido d ON d.PedidoID = o.PedidoID
CROSS JOIN GENERATE_SERIES(1, 600) r;
GO
SELECT COUNT(*) AS FilasOpt FROM dbo.Opt_Ventas;
GO
/* ========== ANTES ========== */
DBCC DROPCLEANBUFFERS;  -- solo en entorno de pruebas
SET STATISTICS IO ON; SET STATISTICS TIME ON;
SELECT ProductoID, SUM(Cantidad) AS Unidades, SUM(Subtotal) AS Ingreso
FROM dbo.Opt_Ventas
WHERE Estado = 'Entregado' AND FechaPedido >= DATEADD(DAY, -90, SYSDATETIME())
GROUP BY ProductoID ORDER BY Unidades DESC;
SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
-- Registrar: logical reads, CPU time, elapsed time y plan (Table Scan / Clustered/Heap Scan).
GO
/* ========== INTERVENCIÓN ========== */
CREATE NONCLUSTERED INDEX IX_OptVentas_Estado_Fecha
    ON dbo.Opt_Ventas (Estado, FechaPedido) INCLUDE (ProductoID, Cantidad, Subtotal);
UPDATE STATISTICS dbo.Opt_Ventas WITH FULLSCAN;
GO
/* ========== DESPUÉS ========== */
DBCC DROPCLEANBUFFERS;
SET STATISTICS IO ON; SET STATISTICS TIME ON;
SELECT ProductoID, SUM(Cantidad) AS Unidades, SUM(Subtotal) AS Ingreso
FROM dbo.Opt_Ventas
WHERE Estado = 'Entregado' AND FechaPedido >= DATEADD(DAY, -90, SYSDATETIME())
GROUP BY ProductoID ORDER BY Unidades DESC;
SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
-- Registrar de nuevo y comparar: debe pasar de scan completo a Index Seek con muchas menos lecturas lógicas.
GO
/* ========== Índices de apoyo en tablas reales (v2.0): búsquedas por estado, fecha y producto ========== */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Pedidos_Estado_Fecha')
    CREATE INDEX IX_Pedidos_Estado_Fecha ON dbo.Pedidos(Estado, FechaPedido) INCLUDE (ClienteID, Total);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Detalle_Producto')
    CREATE INDEX IX_Detalle_Producto ON dbo.DetallePedido(ProductoID) INCLUDE (Cantidad, Subtotal);
GO
