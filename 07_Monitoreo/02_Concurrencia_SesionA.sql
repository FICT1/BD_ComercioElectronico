/* SESIÓN A (ventana 1): mantiene recurso bloqueado con transacción abierta */
USE ComercioElectronicoDB;
BEGIN TRAN;
    UPDATE dbo.Productos SET Precio = Precio * 1.05 WHERE ProductoID = 1;
-- NO hacer COMMIT todavía. Ir a SesionB y luego a 04_Diagnostico.
-- Al terminar el análisis: ROLLBACK;  (o COMMIT) -- primero explicar la causa
