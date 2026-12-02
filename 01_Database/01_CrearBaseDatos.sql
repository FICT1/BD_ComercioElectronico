/* =====================================================================
   Equipo 19 - Gestión de Comercio Electrónico
   VERSIÓN 1.0 - Creación de la base de datos (10 tablas)
   Ejecutar en: instancia principal (Nodo A)
   ===================================================================== */
USE master;
GO
IF DB_ID('ComercioElectronicoDB') IS NOT NULL
BEGIN
    ALTER DATABASE ComercioElectronicoDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ComercioElectronicoDB;
END
GO
CREATE DATABASE ComercioElectronicoDB;
GO
ALTER DATABASE ComercioElectronicoDB SET RECOVERY FULL;
GO
USE ComercioElectronicoDB;
GO

CREATE TABLE dbo.Clientes (
    ClienteID     INT IDENTITY(1,1) CONSTRAINT PK_Clientes PRIMARY KEY,
    Nombre        NVARCHAR(60)  NOT NULL,
    Apellido      NVARCHAR(60)  NOT NULL,
    Email         NVARCHAR(120) NOT NULL CONSTRAINT UQ_Clientes_Email UNIQUE,
    Telefono      VARCHAR(20)   NULL,
    FechaRegistro DATETIME2(0)  NOT NULL CONSTRAINT DF_Clientes_Fecha DEFAULT SYSDATETIME(),
    Activo        BIT           NOT NULL CONSTRAINT DF_Clientes_Activo DEFAULT 1,
    CONSTRAINT CK_Clientes_Email CHECK (Email LIKE '%_@_%._%')
);

CREATE TABLE dbo.Direcciones (
    DireccionID  INT IDENTITY(1,1) CONSTRAINT PK_Direcciones PRIMARY KEY,
    ClienteID    INT           NOT NULL,
    Alias        NVARCHAR(30)  NOT NULL,
    Direccion    NVARCHAR(200) NOT NULL,
    Ciudad       NVARCHAR(60)  NOT NULL,
    Departamento NVARCHAR(60)  NOT NULL,
    EsPrincipal  BIT           NOT NULL CONSTRAINT DF_Dir_Principal DEFAULT 0,
    CONSTRAINT FK_Direcciones_Clientes FOREIGN KEY (ClienteID) REFERENCES dbo.Clientes(ClienteID),
    CONSTRAINT UQ_Direcciones_Cliente_Alias UNIQUE (ClienteID, Alias)
);

CREATE TABLE dbo.Categorias (
    CategoriaID INT IDENTITY(1,1) CONSTRAINT PK_Categorias PRIMARY KEY,
    Nombre      NVARCHAR(60)  NOT NULL CONSTRAINT UQ_Categorias_Nombre UNIQUE,
    Descripcion NVARCHAR(200) NULL
);

CREATE TABLE dbo.Productos (
    ProductoID  INT IDENTITY(1,1) CONSTRAINT PK_Productos PRIMARY KEY,
    CategoriaID INT           NOT NULL,
    SKU         VARCHAR(20)   NOT NULL CONSTRAINT UQ_Productos_SKU UNIQUE,
    Nombre      NVARCHAR(120) NOT NULL,
    Precio      DECIMAL(10,2) NOT NULL,
    Costo       DECIMAL(10,2) NOT NULL,
    Stock       INT           NOT NULL CONSTRAINT DF_Productos_Stock DEFAULT 0,
    Estado      VARCHAR(15)   NOT NULL CONSTRAINT DF_Productos_Estado DEFAULT 'Activo',
    CONSTRAINT FK_Productos_Categorias FOREIGN KEY (CategoriaID) REFERENCES dbo.Categorias(CategoriaID),
    CONSTRAINT CK_Productos_Precio CHECK (Precio > 0),
    CONSTRAINT CK_Productos_Costo  CHECK (Costo >= 0),
    CONSTRAINT CK_Productos_Margen CHECK (Precio >= Costo),
    CONSTRAINT CK_Productos_Stock  CHECK (Stock >= 0),
    CONSTRAINT CK_Productos_Estado CHECK (Estado IN ('Activo','Inactivo','Descontinuado'))
);

CREATE TABLE dbo.Pedidos (
    PedidoID    INT IDENTITY(1,1) CONSTRAINT PK_Pedidos PRIMARY KEY,
    ClienteID   INT           NOT NULL,
    DireccionID INT           NOT NULL,
    FechaPedido DATETIME2(0)  NOT NULL CONSTRAINT DF_Pedidos_Fecha DEFAULT SYSDATETIME(),
    Estado      VARCHAR(15)   NOT NULL CONSTRAINT DF_Pedidos_Estado DEFAULT 'Pendiente',
    Total       DECIMAL(12,2) NOT NULL CONSTRAINT DF_Pedidos_Total DEFAULT 0,
    CONSTRAINT FK_Pedidos_Clientes    FOREIGN KEY (ClienteID)   REFERENCES dbo.Clientes(ClienteID),
    CONSTRAINT FK_Pedidos_Direcciones FOREIGN KEY (DireccionID) REFERENCES dbo.Direcciones(DireccionID),
    CONSTRAINT CK_Pedidos_Estado CHECK (Estado IN ('Pendiente','Pagado','Preparado','Enviado','Entregado','Cancelado')),
    CONSTRAINT CK_Pedidos_Total  CHECK (Total >= 0)
);

CREATE TABLE dbo.DetallePedido (
    DetalleID      INT IDENTITY(1,1) CONSTRAINT PK_DetallePedido PRIMARY KEY,
    PedidoID       INT           NOT NULL,
    ProductoID     INT           NOT NULL,
    Cantidad       INT           NOT NULL,
    PrecioUnitario DECIMAL(10,2) NOT NULL,
    Subtotal       AS (Cantidad * PrecioUnitario) PERSISTED,
    CONSTRAINT FK_Detalle_Pedidos   FOREIGN KEY (PedidoID)   REFERENCES dbo.Pedidos(PedidoID),
    CONSTRAINT FK_Detalle_Productos FOREIGN KEY (ProductoID) REFERENCES dbo.Productos(ProductoID),
    CONSTRAINT UQ_Detalle_Pedido_Producto UNIQUE (PedidoID, ProductoID),
    CONSTRAINT CK_Detalle_Cantidad CHECK (Cantidad > 0),
    CONSTRAINT CK_Detalle_Precio   CHECK (PrecioUnitario > 0)
);

CREATE TABLE dbo.Pagos (
    PagoID     INT IDENTITY(1,1) CONSTRAINT PK_Pagos PRIMARY KEY,
    PedidoID   INT           NOT NULL,
    Monto      DECIMAL(12,2) NOT NULL,
    Metodo     VARCHAR(20)   NOT NULL,
    FechaPago  DATETIME2(0)  NOT NULL CONSTRAINT DF_Pagos_Fecha DEFAULT SYSDATETIME(),
    Referencia VARCHAR(40)   NULL,
    CONSTRAINT FK_Pagos_Pedidos FOREIGN KEY (PedidoID) REFERENCES dbo.Pedidos(PedidoID),
    CONSTRAINT CK_Pagos_Monto  CHECK (Monto > 0),
    CONSTRAINT CK_Pagos_Metodo CHECK (Metodo IN ('Tarjeta','Transferencia','Efectivo','PayPal'))
);

CREATE TABLE dbo.Transportistas (
    TransportistaID INT IDENTITY(1,1) CONSTRAINT PK_Transportistas PRIMARY KEY,
    Nombre   NVARCHAR(80) NOT NULL CONSTRAINT UQ_Transportistas_Nombre UNIQUE,
    Telefono VARCHAR(20)  NULL
);

CREATE TABLE dbo.Envios (
    EnvioID         INT IDENTITY(1,1) CONSTRAINT PK_Envios PRIMARY KEY,
    PedidoID        INT          NOT NULL CONSTRAINT UQ_Envios_Pedido UNIQUE,
    TransportistaID INT          NOT NULL,
    NumeroGuia      VARCHAR(30)  NOT NULL CONSTRAINT UQ_Envios_Guia UNIQUE,
    FechaEnvio      DATETIME2(0) NULL,
    FechaEntrega    DATETIME2(0) NULL,
    Estado          VARCHAR(15)  NOT NULL CONSTRAINT DF_Envios_Estado DEFAULT 'Preparando',
    CONSTRAINT FK_Envios_Pedidos        FOREIGN KEY (PedidoID)        REFERENCES dbo.Pedidos(PedidoID),
    CONSTRAINT FK_Envios_Transportistas FOREIGN KEY (TransportistaID) REFERENCES dbo.Transportistas(TransportistaID),
    CONSTRAINT CK_Envios_Estado CHECK (Estado IN ('Preparando','En ruta','Entregado')),
    CONSTRAINT CK_Envios_Fechas CHECK (FechaEntrega IS NULL OR FechaEnvio IS NULL OR FechaEntrega >= FechaEnvio)
);

CREATE TABLE dbo.AuditoriaPedidos (
    AuditoriaID    INT IDENTITY(1,1) CONSTRAINT PK_AuditoriaPedidos PRIMARY KEY,
    PedidoID       INT           NOT NULL,
    Operacion      VARCHAR(10)   NOT NULL,
    EstadoAnterior VARCHAR(15)   NULL,
    EstadoNuevo    VARCHAR(15)   NULL,
    TotalAnterior  DECIMAL(12,2) NULL,
    TotalNuevo     DECIMAL(12,2) NULL,
    Usuario        NVARCHAR(128) NOT NULL CONSTRAINT DF_Aud_Usuario DEFAULT SUSER_SNAME(),
    FechaHora      DATETIME2(0)  NOT NULL CONSTRAINT DF_Aud_Fecha DEFAULT SYSDATETIME(),
    CONSTRAINT CK_Aud_Operacion CHECK (Operacion IN ('INSERT','UPDATE','DELETE'))
);
GO

/* Índices adicionales (línea base v1.0) */
CREATE INDEX IX_Clientes_Apellido   ON dbo.Clientes(Apellido, Nombre);
CREATE INDEX IX_Direcciones_Cliente ON dbo.Direcciones(ClienteID);
CREATE INDEX IX_Productos_Categoria ON dbo.Productos(CategoriaID);
CREATE INDEX IX_Pedidos_Cliente     ON dbo.Pedidos(ClienteID);
CREATE INDEX IX_Pagos_Pedido        ON dbo.Pagos(PedidoID) INCLUDE (Monto);
GO
PRINT 'Base ComercioElectronicoDB creada (10 tablas, 5 índices adicionales).';
