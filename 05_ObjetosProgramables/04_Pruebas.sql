USE ComercioElectronicoDB;
GO
-- 1) Pedido válido con 2 productos
DECLARE @items dbo.tt_ItemsPedido, @id INT;
INSERT @items VALUES (1, 2), (2, 1);
EXEC dbo.sp_RegistrarPedido @ClienteID = 1, @DireccionID = 1, @Items = @items, @PedidoID = @id OUTPUT;
SELECT @id AS PedidoNuevo;
SELECT * FROM dbo.Pedidos WHERE PedidoID = @id;       -- total = suma del detalle
SELECT * FROM dbo.AuditoriaPedidos WHERE PedidoID = @id;

-- 2) Cantidad > existencia (debe fallar)
DECLARE @items2 dbo.tt_ItemsPedido, @id2 INT;
INSERT @items2 VALUES (10, 50);   -- producto 10 tiene stock 3
BEGIN TRY EXEC dbo.sp_RegistrarPedido 1, 1, @items2, @id2 OUTPUT; END TRY
BEGIN CATCH SELECT ERROR_NUMBER() AS Err, ERROR_MESSAGE() AS Msg; END CATCH;

-- 3) Pago parcial no marca Pagado; pago del saldo sí
DECLARE @p INT = (SELECT MAX(PedidoID) FROM dbo.Pedidos), @saldo DECIMAL(12,2);
SET @saldo = dbo.fn_SaldoPedido(@p);
EXEC dbo.sp_RegistrarPago @p, 1.00, 'Tarjeta', 'TEST-1';
SELECT Estado FROM dbo.Pedidos WHERE PedidoID = @p;    -- Pendiente
SET @saldo = dbo.fn_SaldoPedido(@p);
EXEC dbo.sp_RegistrarPago @p, @saldo, 'Transferencia', 'TEST-2';
SELECT Estado FROM dbo.Pedidos WHERE PedidoID = @p;    -- Pagado

-- 4) Trigger multi-fila: insertar 2 líneas en un solo INSERT
DECLARE @i3 dbo.tt_ItemsPedido, @id3 INT, @dir3 INT = (SELECT TOP 1 DireccionID FROM dbo.Direcciones WHERE ClienteID = 2);
INSERT @i3 VALUES (3, 1), (4, 1), (5, 1);
EXEC dbo.sp_RegistrarPedido 2, @dir3, @i3, @id3 OUTPUT;
SELECT * FROM dbo.DetallePedido WHERE PedidoID = @id3;

-- 5) Más vendidos
EXEC dbo.sp_TopProductos @Top = 5;
SELECT TOP 10 * FROM dbo.vw_StockProductos ORDER BY Stock;
