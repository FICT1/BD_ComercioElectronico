/* SESIÓN B (ventana 2): intenta modificar el mismo registro -> queda bloqueada */
USE ComercioElectronicoDB;
UPDATE dbo.Productos SET Stock = Stock - 1 WHERE ProductoID = 1;   -- se queda esperando
