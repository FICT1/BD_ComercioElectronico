/* DEMO defensa: OPERACIÓN PERMITIDA vs. DENEGADA */
USE ComercioElectronicoDB;
GO
PRINT '--- usr_operador ---';
EXECUTE AS USER = 'usr_operador';
    SELECT TOP 3 * FROM dbo.Productos;                              -- PERMITIDA
    EXEC dbo.sp_ConsultarPedidos @Estado = 'Pendiente';             -- PERMITIDA
    BEGIN TRY DELETE FROM dbo.Pedidos WHERE PedidoID = 1; END TRY   -- DENEGADA
    BEGIN CATCH SELECT 'DELETE Pedidos' AS Operacion, ERROR_MESSAGE() AS Resultado; END CATCH;
    BEGIN TRY SELECT TOP 1 * FROM dbo.AuditoriaPedidos; END TRY     -- DENEGADA
    BEGIN CATCH SELECT 'SELECT Auditoria' AS Operacion, ERROR_MESSAGE() AS Resultado; END CATCH;
REVERT;

PRINT '--- usr_auditor ---';
EXECUTE AS USER = 'usr_auditor';
    SELECT TOP 3 * FROM dbo.AuditoriaPedidos;                       -- PERMITIDA
    BEGIN TRY SELECT TOP 1 * FROM dbo.Clientes; END TRY             -- DENEGADA
    BEGIN CATCH SELECT 'SELECT Clientes' AS Operacion, ERROR_MESSAGE() AS Resultado; END CATCH;
    BEGIN TRY UPDATE dbo.Productos SET Precio = 1 WHERE ProductoID = 1; END TRY  -- DENEGADA
    BEGIN CATCH SELECT 'UPDATE Productos' AS Operacion, ERROR_MESSAGE() AS Resultado; END CATCH;
REVERT;
