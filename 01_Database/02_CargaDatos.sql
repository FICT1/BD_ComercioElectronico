/* =====================================================================
   Carga de datos por script (determinística, ~2,000 registros)
   Ejecutar DESPUÉS de 01_CrearBaseDatos.sql y ANTES de crear triggers
   ===================================================================== */
USE ComercioElectronicoDB;
GO
SET NOCOUNT ON;

INSERT dbo.Categorias(Nombre, Descripcion) VALUES
(N'Electrónica',N'Dispositivos y accesorios'),(N'Hogar',N'Artículos para el hogar'),
(N'Moda',N'Ropa y calzado'),(N'Deportes',N'Equipo deportivo'),
(N'Juguetes',N'Juguetes y juegos'),(N'Belleza',N'Cuidado personal'),
(N'Libros',N'Libros y papelería'),(N'Mascotas',N'Productos para mascotas');

INSERT dbo.Transportistas(Nombre, Telefono) VALUES
(N'Express Nica','22001001'),(N'Cargo Rápido','22001002'),
(N'Envíos del Pacífico','22001003'),(N'Logística Central','22001004');

/* Clientes: 150 */
INSERT dbo.Clientes(Nombre, Apellido, Email, Telefono, FechaRegistro)
SELECT nom, ape,
       LOWER(nom) + '.' + LOWER(ape) + CAST(n AS VARCHAR(5)) + '@correo.com',
       '8' + RIGHT('0000000' + CAST((n * 7919) % 10000000 AS VARCHAR(7)), 7),
       DATEADD(DAY, -((n * 13) % 700), SYSDATETIME())
FROM (SELECT value AS n FROM GENERATE_SERIES(1,150)) g
CROSS APPLY (SELECT
    CHOOSE((n*7) % 10 + 1, N'Ana',N'Luis',N'Maria',N'Jose',N'Carla',N'Pedro',N'Sofia',N'Diego',N'Lucia',N'Mario') AS nom,
    CHOOSE((n*3) % 10 + 1, N'Perez',N'Gomez',N'Lopez',N'Garcia',N'Martinez',N'Rodriguez',N'Hernandez',N'Sandoval',N'Mendoza',N'Castillo') AS ape) x
ORDER BY n;

/* Direcciones: 250 (cada cliente tiene 1; 100 clientes tienen una segunda) */
INSERT dbo.Direcciones(ClienteID, Alias, Direccion, Ciudad, Departamento, EsPrincipal)
SELECT CASE WHEN n <= 150 THEN n ELSE (n * 7) % 150 + 1 END,
       CASE WHEN n <= 150 THEN N'Casa' ELSE N'Trabajo' END,
       N'Barrio ' + CAST(n AS NVARCHAR(5)) + N', de la rotonda 2 cuadras al lago',
       dep, dep,
       CASE WHEN n <= 150 THEN 1 ELSE 0 END
FROM (SELECT value AS n FROM GENERATE_SERIES(1,250)) g
CROSS APPLY (SELECT CHOOSE(n % 6 + 1, N'Managua',N'Masaya',N'Granada',N'León',N'Carazo',N'Chinandega') AS dep) d
ORDER BY n;

/* Productos: 80 */
INSERT dbo.Productos(CategoriaID, SKU, Nombre, Precio, Costo, Stock, Estado)
SELECT c.CategoriaID,
       'SKU' + RIGHT('0000' + CAST(n AS VARCHAR(4)), 4),
       c.Nombre + N' modelo ' + CAST(n AS NVARCHAR(4)),
       ROUND(costo * (1.2 + (n % 5) * 0.1), 2),
       costo,
       300 + (n * 37) % 500,
       'Activo'
FROM (SELECT value AS n, CAST(5 + (value * 13) % 95 AS DECIMAL(10,2)) AS costo FROM GENERATE_SERIES(1,80)) g
JOIN dbo.Categorias c ON c.CategoriaID = g.n % 8 + 1
ORDER BY n;

/* Pedidos: 300 */
INSERT dbo.Pedidos(ClienteID, DireccionID, FechaPedido, Estado, Total)
SELECT cl, dir.DireccionID,
       DATEADD(DAY, -((n * 3) % 180 + 5), SYSDATETIME()),
       CHOOSE(n % 10 + 1, 'Pendiente','Pendiente','Cancelado','Pagado','Pagado','Preparado','Enviado','Enviado','Entregado','Entregado'),
       0
FROM (SELECT value AS n, (value * 11) % 150 + 1 AS cl FROM GENERATE_SERIES(1,300)) g
CROSS APPLY (SELECT TOP 1 DireccionID FROM dbo.Direcciones d WHERE d.ClienteID = g.cl ORDER BY DireccionID) dir
ORDER BY n;

/* Detalle: 1 a 4 líneas por pedido */
INSERT dbo.DetallePedido(PedidoID, ProductoID, Cantidad, PrecioUnitario)
SELECT p, pr.ProductoID, (p + k * 3) % 4 + 1, pr.Precio
FROM (SELECT a.value AS p, b.value AS k FROM GENERATE_SERIES(1,300) a CROSS JOIN GENERATE_SERIES(1,4) b
      WHERE b.value <= a.value % 4 + 1) g
JOIN dbo.Productos pr ON pr.ProductoID = (g.p * 7 + g.k * 13) % 78 + 1
ORDER BY p, k;

/* Totales y existencias coherentes con el detalle */
UPDATE o SET Total = s.t
FROM dbo.Pedidos o
JOIN (SELECT PedidoID, SUM(Subtotal) AS t FROM dbo.DetallePedido GROUP BY PedidoID) s ON s.PedidoID = o.PedidoID;

UPDATE pr SET Stock = pr.Stock - s.q
FROM dbo.Productos pr
JOIN (SELECT d.ProductoID, SUM(d.Cantidad) AS q
      FROM dbo.DetallePedido d JOIN dbo.Pedidos o ON o.PedidoID = d.PedidoID
      WHERE o.Estado <> 'Cancelado' GROUP BY d.ProductoID) s ON s.ProductoID = pr.ProductoID;

/* Pagos: pedidos pagados (completo o en 2 abonos) + abono parcial en algunos pendientes */
INSERT dbo.Pagos(PedidoID, Monto, Metodo, FechaPago, Referencia)
SELECT PedidoID,
       CASE WHEN PedidoID % 2 = 0 THEN Total ELSE ROUND(Total / 2, 2) END,
       CHOOSE(PedidoID % 4 + 1, 'Tarjeta','Transferencia','Efectivo','PayPal'),
       DATEADD(MINUTE, 30, FechaPedido), 'REF-' + CAST(PedidoID AS VARCHAR(6)) + '-A'
FROM dbo.Pedidos WHERE Estado IN ('Pagado','Preparado','Enviado','Entregado');

INSERT dbo.Pagos(PedidoID, Monto, Metodo, FechaPago, Referencia)
SELECT PedidoID, Total - ROUND(Total / 2, 2), 'Transferencia',
       DATEADD(HOUR, 5, FechaPedido), 'REF-' + CAST(PedidoID AS VARCHAR(6)) + '-B'
FROM dbo.Pedidos WHERE Estado IN ('Pagado','Preparado','Enviado','Entregado') AND PedidoID % 2 = 1;

INSERT dbo.Pagos(PedidoID, Monto, Metodo, FechaPago, Referencia)
SELECT PedidoID, ROUND(Total * 0.25, 2), 'Tarjeta', DATEADD(HOUR, 1, FechaPedido), 'REF-' + CAST(PedidoID AS VARCHAR(6)) + '-P'
FROM dbo.Pedidos WHERE Estado = 'Pendiente' AND PedidoID % 4 = 0;

/* Envíos para pedidos preparados / enviados / entregados */
INSERT dbo.Envios(PedidoID, TransportistaID, NumeroGuia, FechaEnvio, FechaEntrega, Estado)
SELECT PedidoID, PedidoID % 4 + 1, 'GU-' + RIGHT('000000' + CAST(PedidoID AS VARCHAR(6)), 6),
       CASE WHEN Estado = 'Preparado' THEN NULL ELSE DATEADD(DAY, 1, FechaPedido) END,
       CASE WHEN Estado = 'Entregado' THEN DATEADD(DAY, 3, FechaPedido) END,
       CASE Estado WHEN 'Preparado' THEN 'Preparando' WHEN 'Enviado' THEN 'En ruta' ELSE 'Entregado' END
FROM dbo.Pedidos WHERE Estado IN ('Preparado','Enviado','Entregado');

/* Ajustes para demostración */
UPDATE dbo.Productos SET Stock = 3 WHERE ProductoID IN (10, 20, 30);
UPDATE dbo.Productos SET Estado = 'Inactivo' WHERE ProductoID = 77;
UPDATE dbo.Productos SET Estado = 'Descontinuado' WHERE ProductoID IN (79, 80);
GO

SELECT 'Clientes' AS Tabla, COUNT(*) AS Filas FROM dbo.Clientes UNION ALL
SELECT 'Direcciones', COUNT(*) FROM dbo.Direcciones UNION ALL
SELECT 'Categorias', COUNT(*) FROM dbo.Categorias UNION ALL
SELECT 'Productos', COUNT(*) FROM dbo.Productos UNION ALL
SELECT 'Pedidos', COUNT(*) FROM dbo.Pedidos UNION ALL
SELECT 'DetallePedido', COUNT(*) FROM dbo.DetallePedido UNION ALL
SELECT 'Pagos', COUNT(*) FROM dbo.Pagos UNION ALL
SELECT 'Transportistas', COUNT(*) FROM dbo.Transportistas UNION ALL
SELECT 'Envios', COUNT(*) FROM dbo.Envios;
-- VERSIÓN 1.0 lista. Hacer: git tag v1.0
