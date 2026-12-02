/* Funciones, tipo de tabla y vistas - ejecutar después de la carga de datos */
USE ComercioElectronicoDB;
GO
CREATE OR ALTER FUNCTION dbo.fn_EstadoStock (@Stock INT)
RETURNS VARCHAR(10)
AS
BEGIN
    RETURN CASE WHEN @Stock <= 0   THEN 'Agotado'
                WHEN @Stock <= 10  THEN 'Bajo'
                WHEN @Stock <= 300 THEN 'Normal'
                ELSE 'Alto' END;
END;
GO
CREATE OR ALTER FUNCTION dbo.fn_SaldoPedido (@PedidoID INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN (SELECT o.Total - ISNULL((SELECT SUM(p.Monto) FROM dbo.Pagos p WHERE p.PedidoID = o.PedidoID), 0)
            FROM dbo.Pedidos o WHERE o.PedidoID = @PedidoID);
END;
GO
IF TYPE_ID('dbo.tt_ItemsPedido') IS NULL
    CREATE TYPE dbo.tt_ItemsPedido AS TABLE (
        ProductoID INT NOT NULL PRIMARY KEY,
        Cantidad   INT NOT NULL CHECK (Cantidad > 0)
    );
GO
CREATE OR ALTER VIEW dbo.vw_ProductosMasVendidos
AS
SELECT p.ProductoID, p.SKU, p.Nombre, c.Nombre AS Categoria,
       SUM(d.Cantidad) AS UnidadesVendidas,
       SUM(d.Subtotal) AS IngresoTotal,
       RANK() OVER (ORDER BY SUM(d.Cantidad) DESC) AS Ranking
FROM dbo.Productos p
JOIN dbo.Categorias c ON c.CategoriaID = p.CategoriaID
JOIN dbo.DetallePedido d ON d.ProductoID = p.ProductoID
JOIN dbo.Pedidos o ON o.PedidoID = d.PedidoID
WHERE o.Estado <> 'Cancelado'
GROUP BY p.ProductoID, p.SKU, p.Nombre, c.Nombre;
GO
CREATE OR ALTER VIEW dbo.vw_EstadoPagosPedidos
AS
SELECT o.PedidoID, o.ClienteID, o.Estado, o.Total,
       ISNULL(pg.Pagado, 0) AS Pagado,
       o.Total - ISNULL(pg.Pagado, 0) AS Saldo,
       CASE WHEN o.Total > 0 AND ISNULL(pg.Pagado, 0) >= o.Total THEN 1 ELSE 0 END AS EstaPagado
FROM dbo.Pedidos o
LEFT JOIN (SELECT PedidoID, SUM(Monto) AS Pagado FROM dbo.Pagos GROUP BY PedidoID) pg ON pg.PedidoID = o.PedidoID;
GO
CREATE OR ALTER VIEW dbo.vw_StockProductos
AS
SELECT ProductoID, SKU, Nombre, Stock, Estado, dbo.fn_EstadoStock(Stock) AS NivelStock
FROM dbo.Productos;
GO
