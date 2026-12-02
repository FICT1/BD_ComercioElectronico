USE ComercioElectronicoDB;
GO
/* 1) Consulta parametrizada: cliente, estado, fecha, pedido (todos opcionales) */
CREATE OR ALTER PROCEDURE dbo.sp_ConsultarPedidos
    @ClienteID INT = NULL, @Estado VARCHAR(15) = NULL,
    @Desde DATE = NULL, @Hasta DATE = NULL, @PedidoID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT p.PedidoID, p.FechaPedido, c.Nombre + N' ' + c.Apellido AS Cliente,
           p.Estado, p.Total, dbo.fn_SaldoPedido(p.PedidoID) AS Saldo
    FROM dbo.Pedidos p
    JOIN dbo.Clientes c ON c.ClienteID = p.ClienteID
    WHERE (@ClienteID IS NULL OR p.ClienteID = @ClienteID)
      AND (@Estado    IS NULL OR p.Estado = @Estado)
      AND (@Desde     IS NULL OR p.FechaPedido >= @Desde)
      AND (@Hasta     IS NULL OR p.FechaPedido < DATEADD(DAY, 1, @Hasta))
      AND (@PedidoID  IS NULL OR p.PedidoID = @PedidoID)
    ORDER BY p.FechaPedido DESC
    OPTION (RECOMPILE);
END;
GO
/* 2) Modificación con validaciones: registrar pedido con varios productos */
CREATE OR ALTER PROCEDURE dbo.sp_RegistrarPedido
    @ClienteID INT, @DireccionID INT, @Items dbo.tt_ItemsPedido READONLY, @PedidoID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Clientes WHERE ClienteID = @ClienteID AND Activo = 1)
            THROW 50010, 'Cliente inexistente o inactivo.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Direcciones WHERE DireccionID = @DireccionID AND ClienteID = @ClienteID)
            THROW 50011, 'La dirección no pertenece al cliente.', 1;
        IF NOT EXISTS (SELECT 1 FROM @Items)
            THROW 50012, 'El pedido debe incluir al menos un producto.', 1;
        IF EXISTS (SELECT 1 FROM @Items i LEFT JOIN dbo.Productos p ON p.ProductoID = i.ProductoID
                   WHERE p.ProductoID IS NULL OR p.Estado <> 'Activo')
            THROW 50013, 'Hay productos inexistentes o no activos.', 1;
        IF EXISTS (SELECT 1 FROM @Items i JOIN dbo.Productos p ON p.ProductoID = i.ProductoID WHERE i.Cantidad > p.Stock)
            THROW 50014, 'Cantidad solicitada superior a la existencia disponible.', 1;

        BEGIN TRAN;
            INSERT dbo.Pedidos(ClienteID, DireccionID) VALUES (@ClienteID, @DireccionID);
            SET @PedidoID = SCOPE_IDENTITY();
            INSERT dbo.DetallePedido(PedidoID, ProductoID, Cantidad, PrecioUnitario)
            SELECT @PedidoID, i.ProductoID, i.Cantidad, p.Precio
            FROM @Items i JOIN dbo.Productos p ON p.ProductoID = i.ProductoID;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO
/* 3) Registrar pago (valida saldo; el trigger marca Pagado) */
CREATE OR ALTER PROCEDURE dbo.sp_RegistrarPago
    @PedidoID INT, @Monto DECIMAL(12,2), @Metodo VARCHAR(20), @Referencia VARCHAR(40) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Estado VARCHAR(15), @Saldo DECIMAL(12,2);
    SELECT @Estado = Estado, @Saldo = dbo.fn_SaldoPedido(PedidoID) FROM dbo.Pedidos WHERE PedidoID = @PedidoID;
    IF @Estado IS NULL    THROW 50030, 'Pedido inexistente.', 1;
    IF @Estado = 'Cancelado' THROW 50031, 'No se puede pagar un pedido cancelado.', 1;
    IF @Monto <= 0        THROW 50032, 'El monto debe ser mayor que cero.', 1;
    IF @Monto > @Saldo    THROW 50033, 'El monto excede el saldo pendiente.', 1;
    INSERT dbo.Pagos(PedidoID, Monto, Metodo, Referencia) VALUES (@PedidoID, @Monto, @Metodo, @Referencia);
    SELECT PedidoID, Estado, Total, dbo.fn_SaldoPedido(PedidoID) AS Saldo FROM dbo.Pedidos WHERE PedidoID = @PedidoID;
END;
GO
/* 4) Cambio de estado con transiciones válidas (restituye stock al cancelar) */
CREATE OR ALTER PROCEDURE dbo.sp_CambiarEstadoPedido @PedidoID INT, @NuevoEstado VARCHAR(15)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @Actual VARCHAR(15) = (SELECT Estado FROM dbo.Pedidos WHERE PedidoID = @PedidoID);
    IF @Actual IS NULL THROW 50040, 'Pedido inexistente.', 1;
    IF NOT EXISTS (SELECT 1 FROM (VALUES ('Pendiente','Cancelado'),('Pagado','Preparado'),('Pagado','Cancelado'),
                   ('Preparado','Enviado'),('Enviado','Entregado')) t(De, A) WHERE De = @Actual AND A = @NuevoEstado)
        THROW 50041, 'Transición de estado no permitida.', 1;
    IF @NuevoEstado = 'Preparado' AND dbo.fn_SaldoPedido(@PedidoID) > 0
        THROW 50042, 'No se puede preparar un pedido con saldo pendiente.', 1;
    IF @NuevoEstado = 'Enviado' AND NOT EXISTS (SELECT 1 FROM dbo.Envios WHERE PedidoID = @PedidoID)
        THROW 50043, 'Cree primero el envío (sp_CrearEnvio).', 1;
    BEGIN TRAN;
        IF @NuevoEstado = 'Cancelado'
            UPDATE pr SET Stock = pr.Stock + d.Cantidad
            FROM dbo.Productos pr JOIN dbo.DetallePedido d ON d.ProductoID = pr.ProductoID WHERE d.PedidoID = @PedidoID;
        UPDATE dbo.Pedidos SET Estado = @NuevoEstado WHERE PedidoID = @PedidoID;
        IF @NuevoEstado = 'Enviado'   UPDATE dbo.Envios SET Estado = 'En ruta', FechaEnvio = SYSDATETIME() WHERE PedidoID = @PedidoID;
        IF @NuevoEstado = 'Entregado' UPDATE dbo.Envios SET Estado = 'Entregado', FechaEntrega = SYSDATETIME() WHERE PedidoID = @PedidoID;
    COMMIT;
END;
GO
/* 5) Crear envío para pedido preparado */
CREATE OR ALTER PROCEDURE dbo.sp_CrearEnvio @PedidoID INT, @TransportistaID INT
AS
BEGIN
    SET NOCOUNT ON;
    IF (SELECT Estado FROM dbo.Pedidos WHERE PedidoID = @PedidoID) <> 'Preparado'
        THROW 50050, 'Solo pedidos en estado Preparado pueden tener envío.', 1;
    INSERT dbo.Envios(PedidoID, TransportistaID, NumeroGuia)
    VALUES (@PedidoID, @TransportistaID, 'GU-' + RIGHT('000000' + CAST(@PedidoID AS VARCHAR(6)), 6));
END;
GO
/* 6) Cancelar pedidos pendientes vencidos (lo usa el Job) */
CREATE OR ALTER PROCEDURE dbo.sp_CancelarPedidosVencidos @Dias INT = 7
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    CREATE TABLE #v (PedidoID INT PRIMARY KEY);
    INSERT #v SELECT PedidoID FROM dbo.Pedidos WHERE Estado = 'Pendiente' AND FechaPedido < DATEADD(DAY, -@Dias, SYSDATETIME());
    BEGIN TRAN;
        UPDATE pr SET Stock = pr.Stock + s.q
        FROM dbo.Productos pr
        JOIN (SELECT d.ProductoID, SUM(d.Cantidad) q FROM dbo.DetallePedido d JOIN #v v ON v.PedidoID = d.PedidoID GROUP BY d.ProductoID) s
          ON s.ProductoID = pr.ProductoID;
        UPDATE dbo.Pedidos SET Estado = 'Cancelado' WHERE PedidoID IN (SELECT PedidoID FROM #v);
    COMMIT;
    SELECT COUNT(*) AS PedidosCancelados FROM #v;
END;
GO
/* 7) Top de productos */
CREATE OR ALTER PROCEDURE dbo.sp_TopProductos @Top INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@Top) * FROM dbo.vw_ProductosMasVendidos ORDER BY UnidadesVendidas DESC;
END;
GO
