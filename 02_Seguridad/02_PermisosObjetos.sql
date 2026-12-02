/* Permisos sobre vistas y procedimientos (ejecutar tras crear los objetos programables) */
USE ComercioElectronicoDB;
GO
GRANT EXECUTE ON dbo.sp_ConsultarPedidos    TO rol_operador_ventas;
GRANT EXECUTE ON dbo.sp_RegistrarPedido     TO rol_operador_ventas;
GRANT EXECUTE ON dbo.sp_RegistrarPago       TO rol_operador_ventas;
GRANT EXECUTE ON dbo.sp_CambiarEstadoPedido TO rol_operador_ventas;
GRANT EXECUTE ON dbo.sp_CrearEnvio          TO rol_operador_ventas;
GRANT EXECUTE ON dbo.sp_TopProductos        TO rol_operador_ventas;
GRANT EXECUTE ON TYPE::dbo.tt_ItemsPedido   TO rol_operador_ventas;
GRANT SELECT  ON dbo.vw_ProductosMasVendidos TO rol_operador_ventas;
GRANT SELECT  ON dbo.vw_StockProductos       TO rol_operador_ventas;
GRANT SELECT  ON dbo.vw_EstadoPagosPedidos   TO rol_operador_ventas;
GRANT SELECT  ON dbo.vw_ProductosMasVendidos TO rol_auditor;
GRANT SELECT  ON dbo.vw_EstadoPagosPedidos   TO rol_auditor;
GRANT EXECUTE ON dbo.sp_ConsultarPedidos     TO rol_auditor;
GRANT EXECUTE ON dbo.sp_TopProductos         TO rol_auditor;
GO
