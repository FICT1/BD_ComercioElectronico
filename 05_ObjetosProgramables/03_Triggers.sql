USE ComercioElectronicoDB;
GO
/* TRIGGER 1 (regla de negocio): valida existencia, descuenta stock y recalcula total.
   Funciona con inserciones/eliminaciones de múltiples filas. */
CREATE OR ALTER TRIGGER dbo.trg_DetallePedido_Reglas
ON dbo.DetallePedido AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ins INT = (SELECT COUNT(*) FROM inserted), @del INT = (SELECT COUNT(*) FROM deleted);
    IF @ins = 0 AND @del = 0 RETURN;

    IF @ins > 0 AND @del > 0
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50020, 'UPDATE no permitido en DetallePedido: elimine y reinserte la línea.', 1;
    END

    IF @ins > 0
    BEGIN
        IF EXISTS (SELECT 1 FROM (SELECT ProductoID, SUM(Cantidad) q FROM inserted GROUP BY ProductoID) i
                   JOIN dbo.Productos p ON p.ProductoID = i.ProductoID WHERE i.q > p.Stock)
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
            THROW 50021, 'Cantidad solicitada superior a la existencia disponible.', 1;
        END
        IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.Productos p ON p.ProductoID = i.ProductoID WHERE p.Estado <> 'Activo')
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
            THROW 50022, 'No se pueden vender productos que no estén Activos.', 1;
        END
        UPDATE p SET Stock = p.Stock - i.q
        FROM dbo.Productos p
        JOIN (SELECT ProductoID, SUM(Cantidad) q FROM inserted GROUP BY ProductoID) i ON i.ProductoID = p.ProductoID;
    END
    ELSE
    BEGIN  -- DELETE: restituye stock si el pedido no está cancelado
        UPDATE p SET Stock = p.Stock + d.q
        FROM dbo.Productos p
        JOIN (SELECT x.ProductoID, SUM(x.Cantidad) q FROM deleted x
              JOIN dbo.Pedidos o ON o.PedidoID = x.PedidoID WHERE o.Estado <> 'Cancelado'
              GROUP BY x.ProductoID) d ON d.ProductoID = p.ProductoID;
    END

    UPDATE o SET Total = ISNULL((SELECT SUM(x.Subtotal) FROM dbo.DetallePedido x WHERE x.PedidoID = o.PedidoID), 0)
    FROM dbo.Pedidos o
    WHERE o.PedidoID IN (SELECT PedidoID FROM inserted UNION SELECT PedidoID FROM deleted);
END;
GO
/* Regla: pedido pagado solo cuando lo recibido >= total */
CREATE OR ALTER TRIGGER dbo.trg_Pagos_Estado
ON dbo.Pagos AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Pedidos o WHERE o.PedidoID IN (SELECT PedidoID FROM inserted) AND o.Estado = 'Cancelado')
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50031, 'No se puede pagar un pedido cancelado.', 1;
    END
    IF EXISTS (SELECT 1 FROM dbo.Pedidos o
               WHERE o.PedidoID IN (SELECT PedidoID FROM inserted)
                 AND (SELECT SUM(Monto) FROM dbo.Pagos x WHERE x.PedidoID = o.PedidoID) > o.Total)
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50033, 'Los pagos exceden el total del pedido.', 1;
    END
    UPDATE o SET Estado = 'Pagado'
    FROM dbo.Pedidos o
    WHERE o.PedidoID IN (SELECT PedidoID FROM inserted) AND o.Estado = 'Pendiente' AND o.Total > 0
      AND (SELECT SUM(Monto) FROM dbo.Pagos x WHERE x.PedidoID = o.PedidoID) >= o.Total;
END;
GO
/* TRIGGER 2 (auditoría): registra cambios de estado/total de pedidos, multi-fila */
CREATE OR ALTER TRIGGER dbo.trg_Pedidos_Auditoria
ON dbo.Pedidos AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.AuditoriaPedidos(PedidoID, Operacion, EstadoAnterior, EstadoNuevo, TotalAnterior, TotalNuevo)
    SELECT i.PedidoID, 'INSERT', NULL, i.Estado, NULL, i.Total
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted)
    UNION ALL
    SELECT i.PedidoID, 'UPDATE', d.Estado, i.Estado, d.Total, i.Total
    FROM inserted i JOIN deleted d ON d.PedidoID = i.PedidoID
    WHERE d.Estado <> i.Estado OR d.Total <> i.Total
    UNION ALL
    SELECT d.PedidoID, 'DELETE', d.Estado, NULL, d.Total, NULL
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted);
END;
GO
