/* ============================================================================
   Proyecto: Sistema de Inventario de Productos Gamer (ASP.NET Core MVC .NET 10)
   Script:   01_Schema.sql
   Motor:    SQL Server 2016+
   Descripción: Creación idempotente de la base de datos BD_GamerInventory,
                tablas normalizadas, restricciones e índices.
   ============================================================================ */

IF DB_ID(N'BD_GamerInventory') IS NULL
BEGIN
    CREATE DATABASE BD_GamerInventory;
END
GO

USE BD_GamerInventory;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ============================================================================
   1. SEGURIDAD Y USUARIOS
   ============================================================================ */

IF OBJECT_ID(N'dbo.Rol', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Rol (
        IdRol   INT IDENTITY(1,1) NOT NULL,
        Nombre  NVARCHAR(50)      NOT NULL,
        Estado  BIT               NOT NULL CONSTRAINT DF_Rol_Estado DEFAULT (1),
        CONSTRAINT PK_Rol PRIMARY KEY CLUSTERED (IdRol),
        CONSTRAINT UQ_Rol_Nombre UNIQUE (Nombre)
    );
END
GO

IF OBJECT_ID(N'dbo.Usuario', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Usuario (
        IdUsuario     INT IDENTITY(1,1) NOT NULL,
        Nombres       NVARCHAR(80)      NOT NULL,
        Apellidos     NVARCHAR(80)      NOT NULL,
        Email         NVARCHAR(120)     NOT NULL,
        PasswordHash  NVARCHAR(256)     NOT NULL,
        IdRol         INT               NOT NULL,
        Estado        BIT               NOT NULL CONSTRAINT DF_Usuario_Estado DEFAULT (1),
        FechaCreacion DATETIME2(0)      NOT NULL CONSTRAINT DF_Usuario_FechaCreacion DEFAULT (SYSDATETIME()),
        CONSTRAINT PK_Usuario PRIMARY KEY CLUSTERED (IdUsuario),
        CONSTRAINT UQ_Usuario_Email UNIQUE (Email),
        CONSTRAINT FK_Usuario_Rol FOREIGN KEY (IdRol) REFERENCES dbo.Rol(IdRol)
    );
END
GO

/* ============================================================================
   2. CATÁLOGO E INVENTARIO DE PRODUCTOS GAMER
   ============================================================================ */

IF OBJECT_ID(N'dbo.Categoria', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Categoria (
        IdCategoria INT IDENTITY(1,1) NOT NULL,
        Nombre      NVARCHAR(80)      NOT NULL,
        Descripcion NVARCHAR(250)     NULL,
        Estado      BIT               NOT NULL CONSTRAINT DF_Categoria_Estado DEFAULT (1),
        CONSTRAINT PK_Categoria PRIMARY KEY CLUSTERED (IdCategoria),
        CONSTRAINT UQ_Categoria_Nombre UNIQUE (Nombre)
    );
END
GO

IF OBJECT_ID(N'dbo.Producto', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Producto (
        IdProducto    INT IDENTITY(1,1) NOT NULL,
        SKU           VARCHAR(30)       NOT NULL,
        Nombre        NVARCHAR(150)     NOT NULL,
        Marca         NVARCHAR(80)      NOT NULL,
        Descripcion   NVARCHAR(500)     NULL,
        IdCategoria   INT               NOT NULL,
        PrecioVenta   DECIMAL(10,2)     NOT NULL,
        ImagenUrl     NVARCHAR(300)     NULL,
        Estado        BIT               NOT NULL CONSTRAINT DF_Producto_Estado DEFAULT (1),
        FechaCreacion DATETIME2(0)      NOT NULL CONSTRAINT DF_Producto_FechaCreacion DEFAULT (SYSDATETIME()),
        CONSTRAINT PK_Producto PRIMARY KEY CLUSTERED (IdProducto),
        CONSTRAINT UQ_Producto_SKU UNIQUE (SKU),
        CONSTRAINT CK_Producto_PrecioVenta CHECK (PrecioVenta >= 0),
        CONSTRAINT FK_Producto_Categoria FOREIGN KEY (IdCategoria) REFERENCES dbo.Categoria(IdCategoria)
    );
END
GO

IF OBJECT_ID(N'dbo.Inventario', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Inventario (
        IdInventario       INT IDENTITY(1,1) NOT NULL,
        IdProducto         INT               NOT NULL,
        StockActual        INT               NOT NULL CONSTRAINT DF_Inventario_StockActual DEFAULT (0),
        StockMinimo        INT               NOT NULL CONSTRAINT DF_Inventario_StockMinimo DEFAULT (5),
        Ubicacion          NVARCHAR(80)      NULL,
        FechaActualizacion DATETIME2(0)      NOT NULL CONSTRAINT DF_Inventario_FechaActualizacion DEFAULT (SYSDATETIME()),
        CONSTRAINT PK_Inventario PRIMARY KEY CLUSTERED (IdInventario),
        CONSTRAINT UQ_Inventario_IdProducto UNIQUE (IdProducto),
        CONSTRAINT CK_Inventario_StockActual CHECK (StockActual >= 0),
        CONSTRAINT CK_Inventario_StockMinimo CHECK (StockMinimo >= 0),
        CONSTRAINT FK_Inventario_Producto FOREIGN KEY (IdProducto) REFERENCES dbo.Producto(IdProducto)
    );
END
GO

/* ============================================================================
   3. DOCUMENTOS COMERCIALES (FACTURA / BOLETA) Y DETALLE
   ============================================================================ */

IF OBJECT_ID(N'dbo.TipoDocumento', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TipoDocumento (
        IdTipoDocumento INT IDENTITY(1,1) NOT NULL,
        Codigo          VARCHAR(10)       NOT NULL,
        Nombre          NVARCHAR(60)      NOT NULL,
        AplicaIGV       BIT               NOT NULL CONSTRAINT DF_TipoDocumento_AplicaIGV DEFAULT (1),
        Estado          BIT               NOT NULL CONSTRAINT DF_TipoDocumento_Estado DEFAULT (1),
        CONSTRAINT PK_TipoDocumento PRIMARY KEY CLUSTERED (IdTipoDocumento),
        CONSTRAINT UQ_TipoDocumento_Codigo UNIQUE (Codigo)
    );
END
GO

IF OBJECT_ID(N'dbo.Documento', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Documento (
        IdDocumento     INT IDENTITY(1,1) NOT NULL,
        IdTipoDocumento INT               NOT NULL,
        TipoOperacion   VARCHAR(10)       NOT NULL,
        Serie           VARCHAR(10)       NOT NULL,
        Numero          VARCHAR(20)       NOT NULL,
        FechaEmision    DATE              NOT NULL,
        RucDni          VARCHAR(15)       NOT NULL,
        RazonSocial     NVARCHAR(150)     NOT NULL,
        SubTotal        DECIMAL(12,2)     NOT NULL,
        IGV             DECIMAL(12,2)     NOT NULL,
        MontoTotal      DECIMAL(12,2)     NOT NULL,
        RutaArchivo     NVARCHAR(300)     NULL,
        NombreArchivo   NVARCHAR(200)     NULL,
        IdUsuario       INT               NOT NULL,
        FechaRegistro   DATETIME2(0)      NOT NULL CONSTRAINT DF_Documento_FechaRegistro DEFAULT (SYSDATETIME()),
        Estado          BIT               NOT NULL CONSTRAINT DF_Documento_Estado DEFAULT (1),
        CONSTRAINT PK_Documento PRIMARY KEY CLUSTERED (IdDocumento),
        CONSTRAINT CK_Documento_TipoOperacion CHECK (TipoOperacion IN ('INGRESO', 'EGRESO')),
        CONSTRAINT CK_Documento_Montos CHECK (SubTotal >= 0 AND IGV >= 0 AND MontoTotal >= 0),
        CONSTRAINT UQ_Documento_Tipo_Serie_Numero UNIQUE (IdTipoDocumento, Serie, Numero),
        CONSTRAINT FK_Documento_TipoDocumento FOREIGN KEY (IdTipoDocumento) REFERENCES dbo.TipoDocumento(IdTipoDocumento),
        CONSTRAINT FK_Documento_Usuario FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario(IdUsuario)
    );
END
GO

IF OBJECT_ID(N'dbo.DetalleDocumento', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DetalleDocumento (
        IdDetalleDocumento INT IDENTITY(1,1) NOT NULL,
        IdDocumento        INT               NOT NULL,
        IdProducto         INT               NOT NULL,
        Cantidad           INT               NOT NULL,
        MontoUnitario      DECIMAL(10,2)     NOT NULL,
        SubTotal           AS CAST(Cantidad * MontoUnitario AS DECIMAL(12,2)) PERSISTED,
        CONSTRAINT PK_DetalleDocumento PRIMARY KEY CLUSTERED (IdDetalleDocumento),
        CONSTRAINT CK_DetalleDocumento_Cantidad CHECK (Cantidad > 0),
        CONSTRAINT CK_DetalleDocumento_MontoUnitario CHECK (MontoUnitario >= 0),
        CONSTRAINT FK_DetalleDocumento_Documento FOREIGN KEY (IdDocumento) REFERENCES dbo.Documento(IdDocumento),
        CONSTRAINT FK_DetalleDocumento_Producto FOREIGN KEY (IdProducto) REFERENCES dbo.Producto(IdProducto)
    );
END
GO

/* ============================================================================
   4. KARDEX OPERATIVO (INGRESOS Y EGRESOS)
   ============================================================================ */

IF OBJECT_ID(N'dbo.RegistroProducto', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.RegistroProducto (
        IdRegistro        INT IDENTITY(1,1) NOT NULL,
        IdProducto        INT               NOT NULL,
        IdDocumento       INT               NULL,
        CantidadIngresada INT               NOT NULL,
        CostoUnitario     DECIMAL(10,2)     NOT NULL,
        FechaIngreso      DATETIME2(0)      NOT NULL CONSTRAINT DF_RegistroProducto_FechaIngreso DEFAULT (SYSDATETIME()),
        Observacion       NVARCHAR(250)     NULL,
        IdUsuario         INT               NOT NULL,
        CONSTRAINT PK_RegistroProducto PRIMARY KEY CLUSTERED (IdRegistro),
        CONSTRAINT CK_RegistroProducto_Cantidad CHECK (CantidadIngresada > 0),
        CONSTRAINT CK_RegistroProducto_Costo CHECK (CostoUnitario >= 0),
        CONSTRAINT FK_RegistroProducto_Producto FOREIGN KEY (IdProducto) REFERENCES dbo.Producto(IdProducto),
        CONSTRAINT FK_RegistroProducto_Documento FOREIGN KEY (IdDocumento) REFERENCES dbo.Documento(IdDocumento),
        CONSTRAINT FK_RegistroProducto_Usuario FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario(IdUsuario)
    );
END
GO

IF OBJECT_ID(N'dbo.Egresos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Egresos (
        IdEgreso       INT IDENTITY(1,1) NOT NULL,
        IdProducto     INT               NOT NULL,
        IdDocumento    INT               NULL,
        CantidadSalida INT               NOT NULL,
        PrecioUnitario DECIMAL(10,2)     NOT NULL,
        Motivo         NVARCHAR(50)      NOT NULL CONSTRAINT DF_Egresos_Motivo DEFAULT (N'Venta'),
        FechaEgreso    DATETIME2(0)      NOT NULL CONSTRAINT DF_Egresos_FechaEgreso DEFAULT (SYSDATETIME()),
        IdUsuario      INT               NOT NULL,
        CONSTRAINT PK_Egresos PRIMARY KEY CLUSTERED (IdEgreso),
        CONSTRAINT CK_Egresos_Cantidad CHECK (CantidadSalida > 0),
        CONSTRAINT CK_Egresos_Precio CHECK (PrecioUnitario >= 0),
        CONSTRAINT FK_Egresos_Producto FOREIGN KEY (IdProducto) REFERENCES dbo.Producto(IdProducto),
        CONSTRAINT FK_Egresos_Documento FOREIGN KEY (IdDocumento) REFERENCES dbo.Documento(IdDocumento),
        CONSTRAINT FK_Egresos_Usuario FOREIGN KEY (IdUsuario) REFERENCES dbo.Usuario(IdUsuario)
    );
END
GO

/* ============================================================================
   5. ÍNDICES PARA REPORTES Y CONSULTAS FRECUENTES
   ============================================================================ */
-- Crear solo los índices faltantes. SQL dinámico evita diagnósticos de
-- creación duplicada en el editor cuando el índice ya existe.

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Producto_IdCategoria' AND object_id = OBJECT_ID(N'dbo.Producto'))
BEGIN
    EXEC sys.sp_executesql N'CREATE NONCLUSTERED INDEX IX_Producto_IdCategoria ON dbo.Producto (IdCategoria) INCLUDE (Nombre, Marca, PrecioVenta, Estado);';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Documento_FechaEmision' AND object_id = OBJECT_ID(N'dbo.Documento'))
BEGIN
    EXEC sys.sp_executesql N'CREATE NONCLUSTERED INDEX IX_Documento_FechaEmision ON dbo.Documento (FechaEmision DESC) INCLUDE (IdTipoDocumento, TipoOperacion, Serie, Numero, MontoTotal, Estado);';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Documento_IdTipoDocumento' AND object_id = OBJECT_ID(N'dbo.Documento'))
BEGIN
    EXEC sys.sp_executesql N'CREATE NONCLUSTERED INDEX IX_Documento_IdTipoDocumento ON dbo.Documento (IdTipoDocumento, TipoOperacion);';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_DetalleDocumento_IdDocumento' AND object_id = OBJECT_ID(N'dbo.DetalleDocumento'))
BEGIN
    EXEC sys.sp_executesql N'CREATE NONCLUSTERED INDEX IX_DetalleDocumento_IdDocumento ON dbo.DetalleDocumento (IdDocumento) INCLUDE (IdProducto, Cantidad, MontoUnitario, SubTotal);';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_RegistroProducto_FechaIngreso' AND object_id = OBJECT_ID(N'dbo.RegistroProducto'))
BEGIN
    EXEC sys.sp_executesql N'CREATE NONCLUSTERED INDEX IX_RegistroProducto_FechaIngreso ON dbo.RegistroProducto (FechaIngreso DESC) INCLUDE (IdProducto, IdDocumento, CantidadIngresada, CostoUnitario);';
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Egresos_FechaEgreso' AND object_id = OBJECT_ID(N'dbo.Egresos'))
BEGIN
    EXEC sys.sp_executesql N'CREATE NONCLUSTERED INDEX IX_Egresos_FechaEgreso ON dbo.Egresos (FechaEgreso DESC) INCLUDE (IdProducto, IdDocumento, CantidadSalida, PrecioUnitario, Motivo);';
END
GO

PRINT N'01_Schema.sql ejecutado correctamente.';
GO

/* ============================================================================
   Proyecto: Sistema de Inventario de Productos Gamer (ASP.NET Core MVC .NET 10)
   Script:   02_SeedData.sql
   Descripción: Carga idempotente de datos semilla (Roles, Usuarios, Categorías,
                Tipos de Documento, Productos Gamer, Inventario y documentos
                de ejemplo de Ingreso y Egreso).
   ============================================================================ */

USE BD_GamerInventory;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

/* ============================================================================
   1. ROLES
   ============================================================================ */
IF NOT EXISTS (SELECT 1 FROM dbo.Rol WHERE Nombre = N'Administrador')
    INSERT INTO dbo.Rol (Nombre, Estado) VALUES (N'Administrador', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Rol WHERE Nombre = N'Almacenero')
    INSERT INTO dbo.Rol (Nombre, Estado) VALUES (N'Almacenero', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Rol WHERE Nombre = N'Vendedor')
    INSERT INTO dbo.Rol (Nombre, Estado) VALUES (N'Vendedor', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Rol WHERE Nombre = N'Cliente')
    INSERT INTO dbo.Rol (Nombre, Estado) VALUES (N'Cliente', 1);
GO

/* ============================================================================
   2. USUARIOS DE PRUEBA
   ============================================================================ */
DECLARE @IdRolAdmin      INT = (SELECT IdRol FROM dbo.Rol WHERE Nombre = N'Administrador');
DECLARE @IdRolAlmacenero INT = (SELECT IdRol FROM dbo.Rol WHERE Nombre = N'Almacenero');
DECLARE @IdRolVendedor   INT = (SELECT IdRol FROM dbo.Rol WHERE Nombre = N'Vendedor');
DECLARE @IdRolCliente    INT = (SELECT IdRol FROM dbo.Rol WHERE Nombre = N'Cliente');

IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = N'admin@gamerstore.pe')
    INSERT INTO dbo.Usuario (Nombres, Apellidos, Email, PasswordHash, IdRol, Estado)
    VALUES (N'Carlos', N'Mendoza Ruiz', N'admin@gamerstore.pe', N'AQAAAAIAAYagAAAAEGHmiL+++uqHqB1f+4ma5X8JN/MUq7Bjf5+zVF9EK5HSfoHmangj/iTzMxmqffnWXQ==', @IdRolAdmin, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = N'almacen@gamerstore.pe')
    INSERT INTO dbo.Usuario (Nombres, Apellidos, Email, PasswordHash, IdRol, Estado)
    VALUES (N'Lucía', N'Paredes Vega', N'almacen@gamerstore.pe', N'AQAAAAIAAYagAAAAEGpjIV+51gp9h1DZ8V4VUL22G2mfgmkSKEBKZuDg5U2FB8o/xVUoqehZTdpJ+3mRcA==', @IdRolAlmacenero, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = N'vendedor@gamerstore.pe')
    INSERT INTO dbo.Usuario (Nombres, Apellidos, Email, PasswordHash, IdRol, Estado)
    VALUES (N'Diego', N'Salazar Quispe', N'vendedor@gamerstore.pe', N'AQAAAAIAAYagAAAAECeN8KDwDRWGQw4yl93psHbVPJ0DlWncLr2VHTbGlcZ/oky5+7uhM+BcDjWBS6KEwg==', @IdRolVendedor, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = N'cliente@gamerstore.pe')
    INSERT INTO dbo.Usuario (Nombres, Apellidos, Email, PasswordHash, IdRol, Estado)
    VALUES (N'Valeria', N'Torres Chávez', N'cliente@gamerstore.pe', N'AQAAAAIAAYagAAAAEJ6193wdG45aeBYp43T/jEnERKjydZ4rXllnxsq24RHg4qD2QmGPX7QN2wN/QWQ4eg==', @IdRolCliente, 1);
UPDATE dbo.Usuario SET PasswordHash = N'AQAAAAIAAYagAAAAEGHmiL+++uqHqB1f+4ma5X8JN/MUq7Bjf5+zVF9EK5HSfoHmangj/iTzMxmqffnWXQ==' WHERE Email = N'admin@gamerstore.pe' AND PasswordHash = N'SEED_Admin123!';
UPDATE dbo.Usuario SET PasswordHash = N'AQAAAAIAAYagAAAAEGpjIV+51gp9h1DZ8V4VUL22G2mfgmkSKEBKZuDg5U2FB8o/xVUoqehZTdpJ+3mRcA==' WHERE Email = N'almacen@gamerstore.pe' AND PasswordHash = N'SEED_Almacen123!';
UPDATE dbo.Usuario SET PasswordHash = N'AQAAAAIAAYagAAAAECeN8KDwDRWGQw4yl93psHbVPJ0DlWncLr2VHTbGlcZ/oky5+7uhM+BcDjWBS6KEwg==' WHERE Email = N'vendedor@gamerstore.pe' AND PasswordHash = N'SEED_Vendedor123!';
UPDATE dbo.Usuario SET PasswordHash = N'AQAAAAIAAYagAAAAEJ6193wdG45aeBYp43T/jEnERKjydZ4rXllnxsq24RHg4qD2QmGPX7QN2wN/QWQ4eg==' WHERE Email = N'cliente@gamerstore.pe' AND PasswordHash = N'SEED_Cliente123!';

GO

/* ============================================================================
   3. CATEGORÍAS GAMER
   ============================================================================ */
IF NOT EXISTS (SELECT 1 FROM dbo.Categoria WHERE Nombre = N'Tarjetas Gráficas')
    INSERT INTO dbo.Categoria (Nombre, Descripcion, Estado)
    VALUES (N'Tarjetas Gráficas', N'GPUs dedicadas NVIDIA GeForce RTX y AMD Radeon RX para gaming y creación.', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Categoria WHERE Nombre = N'Periféricos')
    INSERT INTO dbo.Categoria (Nombre, Descripcion, Estado)
    VALUES (N'Periféricos', N'Teclados mecánicos, mouse inalámbricos, headsets y mousepads RGB.', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Categoria WHERE Nombre = N'Monitores Gamer')
    INSERT INTO dbo.Categoria (Nombre, Descripcion, Estado)
    VALUES (N'Monitores Gamer', N'Pantallas IPS/OLED de alta tasa de refresco (144Hz a 240Hz).', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Categoria WHERE Nombre = N'Sillas Gamer')
    INSERT INTO dbo.Categoria (Nombre, Descripcion, Estado)
    VALUES (N'Sillas Gamer', N'Sillas ergonómicas con soporte lumbar y reclinación 180°.', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Categoria WHERE Nombre = N'Procesadores')
    INSERT INTO dbo.Categoria (Nombre, Descripcion, Estado)
    VALUES (N'Procesadores', N'CPUs de alto rendimiento AMD Ryzen e Intel Core para PC Gamer.', 1);

IF NOT EXISTS (SELECT 1 FROM dbo.Categoria WHERE Nombre = N'Consolas y Accesorios')
    INSERT INTO dbo.Categoria (Nombre, Descripcion, Estado)
    VALUES (N'Consolas y Accesorios', N'Consolas de última generación, mandos y almacenamiento NVMe.', 1);
GO

/* ============================================================================
   4. TIPOS DE DOCUMENTO (FACTURA, BOLETA, GUÍA, NOTA DE CRÉDITO)
   ============================================================================ */
IF NOT EXISTS (SELECT 1 FROM dbo.TipoDocumento WHERE Codigo = 'FAC')
    INSERT INTO dbo.TipoDocumento (Codigo, Nombre, AplicaIGV, Estado)
    VALUES ('FAC', N'Factura Electrónica', 1, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.TipoDocumento WHERE Codigo = 'BOL')
    INSERT INTO dbo.TipoDocumento (Codigo, Nombre, AplicaIGV, Estado)
    VALUES ('BOL', N'Boleta de Venta', 1, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.TipoDocumento WHERE Codigo = 'GR')
    INSERT INTO dbo.TipoDocumento (Codigo, Nombre, AplicaIGV, Estado)
    VALUES ('GR', N'Guía de Remisión', 0, 1);

IF NOT EXISTS (SELECT 1 FROM dbo.TipoDocumento WHERE Codigo = 'NC')
    INSERT INTO dbo.TipoDocumento (Codigo, Nombre, AplicaIGV, Estado)
    VALUES ('NC', N'Nota de Crédito', 1, 1);
GO

/* ============================================================================
   5. PRODUCTOS GAMER E INVENTARIO INICIAL (10 PRODUCTOS)
   ============================================================================ */
DECLARE @CatGPU INT = (SELECT IdCategoria FROM dbo.Categoria WHERE Nombre = N'Tarjetas Gráficas');
DECLARE @CatPER INT = (SELECT IdCategoria FROM dbo.Categoria WHERE Nombre = N'Periféricos');
DECLARE @CatMON INT = (SELECT IdCategoria FROM dbo.Categoria WHERE Nombre = N'Monitores Gamer');
DECLARE @CatSIL INT = (SELECT IdCategoria FROM dbo.Categoria WHERE Nombre = N'Sillas Gamer');
DECLARE @CatCPU INT = (SELECT IdCategoria FROM dbo.Categoria WHERE Nombre = N'Procesadores');
DECLARE @CatCON INT = (SELECT IdCategoria FROM dbo.Categoria WHERE Nombre = N'Consolas y Accesorios');

DECLARE @SeedProductos TABLE (
    SKU         VARCHAR(30),
    Nombre      NVARCHAR(150),
    Marca       NVARCHAR(80),
    Descripcion NVARCHAR(500),
    IdCategoria INT,
    PrecioVenta DECIMAL(10,2),
    ImagenUrl   NVARCHAR(300),
    StockActual INT,
    StockMinimo INT,
    Ubicacion   NVARCHAR(80)
);

INSERT INTO @SeedProductos (SKU, Nombre, Marca, Descripcion, IdCategoria, PrecioVenta, ImagenUrl, StockActual, StockMinimo, Ubicacion)
VALUES
('GPU-RTX4070S', N'ASUS Dual GeForce RTX 4070 Super OC 12GB GDDR6X', N'ASUS / NVIDIA', N'Tarjeta gráfica con DLSS 3.5 y doble ventilador Axial-tech.', @CatGPU, 2899.00, N'/images/productos/rtx4070s.png', 8, 4, N'Estante A-01'),
('GPU-RX7800XT', N'Sapphire Pulse AMD Radeon RX 7800 XT 16GB GDDR6', N'Sapphire / AMD', N'GPU 1440p Ultra con arquitectura RDNA 3 y 16GB VRAM.', @CatGPU, 2350.00, N'/images/productos/rx7800xt.png', 3, 5, N'Estante A-02'), -- Stock bajo
('PER-GPX2',     N'Logitech G Pro X Superlight 2 Lightspeed Negro', N'Logitech G', N'Mouse gamer inalámbrico ultraligero 60g con sensor HERO 2.', @CatPER, 649.00, N'/images/productos/gprox2.png', 18, 6, N'Vitrina B-01'),
('PER-HUNTSMAN', N'Razer Huntsman V3 Pro TKL Switches Ópticos', N'Razer', N'Teclado mecánico Tenkeyless con Rapid Trigger ajustable.', @CatPER, 899.00, N'/images/productos/huntsmanv3.png', 4, 5, N'Vitrina B-02'), -- Stock bajo
('PER-CLOUD3',   N'HyperX Cloud III Wireless DTS Headphone:X', N'HyperX', N'Audífonos inalámbricos hasta 120 horas de batería.', @CatPER, 579.00, N'/images/productos/cloud3w.png', 14, 5, N'Vitrina B-03'),
('MON-LG27GR',   N'LG UltraGear 27GS75Q-B 27" QHD 180Hz IPS 1ms', N'LG', N'Monitor gamer 2560x1440 compatible con G-SYNC y FreeSync.', @CatMON, 1299.00, N'/images/productos/lg27gr.png', 7, 3, N'Rack C-01'),
('SIL-ARMOR',    N'Cougar Armor One Royal Negro/Dorado', N'Cougar', N'Silla gamer ergonómica con estructura de acero y cuero PVC.', @CatSIL, 799.00, N'/images/productos/cougar_armor.png', 0, 2, N'Zona D-01'), -- Agotado
('CPU-R7-7800X3D', N'AMD Ryzen 7 7800X3D 8-Core 5.0GHz AM5', N'AMD', N'Procesador líder en gaming con tecnología 3D V-Cache.', @CatCPU, 1890.00, N'/images/productos/r7_7800x3d.png', 10, 4, N'Bóveda E-01'),
('CON-PS5SLIM',  N'Consola PlayStation 5 Slim 1TB Edición Lector', N'Sony', N'Consola PS5 Slim con SSD ultra rápido 1TB y DualSense.', @CatCON, 2499.00, N'/images/productos/ps5_slim.png', 6, 3, N'Bóveda E-02'),
('CON-SN850X2T', N'WD_BLACK SN850X 2TB NVMe PCIe 4.0 con Disipador', N'Western Digital', N'SSD M.2 hasta 7300 MB/s compatible con PC Gamer y PS5.', @CatCON, 749.00, N'/images/productos/sn850x_2tb.png', 12, 5, N'Vitrina B-04');

INSERT INTO dbo.Producto (SKU, Nombre, Marca, Descripcion, IdCategoria, PrecioVenta, ImagenUrl, Estado)
SELECT s.SKU, s.Nombre, s.Marca, s.Descripcion, s.IdCategoria, s.PrecioVenta, s.ImagenUrl, 1
FROM @SeedProductos s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Producto p WHERE p.SKU = s.SKU);

INSERT INTO dbo.Inventario (IdProducto, StockActual, StockMinimo, Ubicacion)
SELECT p.IdProducto, s.StockActual, s.StockMinimo, s.Ubicacion
FROM @SeedProductos s
INNER JOIN dbo.Producto p ON p.SKU = s.SKU
WHERE NOT EXISTS (SELECT 1 FROM dbo.Inventario i WHERE i.IdProducto = p.IdProducto);
GO

/* ============================================================================
   6. DOCUMENTOS DE EJEMPLO (1 INGRESO CON FACTURA Y 1 EGRESO CON BOLETA)
   ============================================================================ */
DECLARE @IdTipoFac INT = (SELECT IdTipoDocumento FROM dbo.TipoDocumento WHERE Codigo = 'FAC');
DECLARE @IdTipoBol INT = (SELECT IdTipoDocumento FROM dbo.TipoDocumento WHERE Codigo = 'BOL');
DECLARE @IdAlmacenero INT = (SELECT IdUsuario FROM dbo.Usuario WHERE Email = N'almacen@gamerstore.pe');
DECLARE @IdVendedor   INT = (SELECT IdUsuario FROM dbo.Usuario WHERE Email = N'vendedor@gamerstore.pe');

DECLARE @IdProd1 INT = (SELECT IdProducto FROM dbo.Producto WHERE SKU = 'GPU-RTX4070S');
DECLARE @IdProd2 INT = (SELECT IdProducto FROM dbo.Producto WHERE SKU = 'PER-GPX2');
DECLARE @IdProd3 INT = (SELECT IdProducto FROM dbo.Producto WHERE SKU = 'CPU-R7-7800X3D');
DECLARE @IdProd4 INT = (SELECT IdProducto FROM dbo.Producto WHERE SKU = 'PER-CLOUD3');

-- 6.1 Documento INGRESO (Factura proveedor F001-00000125)
IF NOT EXISTS (
    SELECT 1 FROM dbo.Documento
    WHERE IdTipoDocumento = @IdTipoFac AND Serie = 'F001' AND Numero = '00000125'
)
BEGIN
    -- Detalle:
    -- 4 x 2300.00 = 9200.00
    -- 10 x 450.00 = 4500.00
    -- 5 x 1450.00 = 7250.00
    -- SubTotal = 20950.00 | IGV (18%) = 3771.00 | MontoTotal = 24721.00
    INSERT INTO dbo.Documento (
        IdTipoDocumento, TipoOperacion, Serie, Numero, FechaEmision,
        RucDni, RazonSocial, SubTotal, IGV, MontoTotal,
        RutaArchivo, NombreArchivo, IdUsuario, Estado
    )
    VALUES (
        @IdTipoFac, 'INGRESO', 'F001', '00000125', DATEADD(DAY, -7, CAST(GETDATE() AS DATE)),
        '20512345678', N'IMPORTADORA TECH GAMING SAC', 20950.00, 3771.00, 24721.00,
        NULL, NULL, @IdAlmacenero, 1
    );

    DECLARE @IdDocIngreso INT = SCOPE_IDENTITY();

    INSERT INTO dbo.DetalleDocumento (IdDocumento, IdProducto, Cantidad, MontoUnitario)
    VALUES
        (@IdDocIngreso, @IdProd1, 4, 2300.00),
        (@IdDocIngreso, @IdProd2, 10, 450.00),
        (@IdDocIngreso, @IdProd3, 5, 1450.00);

    INSERT INTO dbo.RegistroProducto (IdProducto, IdDocumento, CantidadIngresada, CostoUnitario, FechaIngreso, Observacion, IdUsuario)
    VALUES
        (@IdProd1, @IdDocIngreso, 4, 2300.00, DATEADD(DAY, -7, SYSDATETIME()), N'Reposición inicial GPU RTX 4070 Super', @IdAlmacenero),
        (@IdProd2, @IdDocIngreso, 10, 450.00, DATEADD(DAY, -7, SYSDATETIME()), N'Lote mouse Logitech G Pro X2', @IdAlmacenero),
        (@IdProd3, @IdDocIngreso, 5, 1450.00, DATEADD(DAY, -7, SYSDATETIME()), N'Lote procesadores Ryzen 7 7800X3D', @IdAlmacenero);
END

-- 6.2 Documento EGRESO (Boleta venta cliente B001-00000042)
IF NOT EXISTS (
    SELECT 1 FROM dbo.Documento
    WHERE IdTipoDocumento = @IdTipoBol AND Serie = 'B001' AND Numero = '00000042'
)
BEGIN
    -- Detalle:
    -- 1 x 649.00 = 649.00
    -- 1 x 579.00 = 579.00
    -- SubTotal = 1228.00 | IGV (18%) = 221.04 | MontoTotal = 1449.04
    INSERT INTO dbo.Documento (
        IdTipoDocumento, TipoOperacion, Serie, Numero, FechaEmision,
        RucDni, RazonSocial, SubTotal, IGV, MontoTotal,
        RutaArchivo, NombreArchivo, IdUsuario, Estado
    )
    VALUES (
        @IdTipoBol, 'EGRESO', 'B001', '00000042', DATEADD(DAY, -2, CAST(GETDATE() AS DATE)),
        '74589632', N'VALERIA TORRES CHAVEZ', 1228.00, 221.04, 1449.04,
        NULL, NULL, @IdVendedor, 1
    );

    DECLARE @IdDocEgreso INT = SCOPE_IDENTITY();

    INSERT INTO dbo.DetalleDocumento (IdDocumento, IdProducto, Cantidad, MontoUnitario)
    VALUES
        (@IdDocEgreso, @IdProd2, 1, 649.00),
        (@IdDocEgreso, @IdProd4, 1, 579.00);

    INSERT INTO dbo.Egresos (IdProducto, IdDocumento, CantidadSalida, PrecioUnitario, Motivo, FechaEgreso, IdUsuario)
    VALUES
        (@IdProd2, @IdDocEgreso, 1, 649.00, N'Venta', DATEADD(DAY, -2, SYSDATETIME()), @IdVendedor),
        (@IdProd4, @IdDocEgreso, 1, 579.00, N'Venta', DATEADD(DAY, -2, SYSDATETIME()), @IdVendedor);
END
GO

PRINT N'02_SeedData.sql ejecutado correctamente.';
GO

/* ============================================================================
   Proyecto: Sistema de Inventario de Productos Gamer (ASP.NET Core MVC .NET 10)
   Script:   03_StoredProcedures_CRUD.sql
   Descripción: Procedimientos almacenados para Autenticación, Usuarios, Roles,
                Categorías, Tipos de Documento, Productos e Inventario.
   ============================================================================ */

USE BD_GamerInventory;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ============================================================================
   1. AUTENTICACIÓN Y USUARIOS
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_Usuario_Autenticar
    @Email NVARCHAR(120)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.IdUsuario,
        u.Nombres,
        u.Apellidos,
        u.Email,
        u.PasswordHash,
        u.IdRol,
        r.Nombre AS NombreRol,
        u.Estado
    FROM dbo.Usuario u
    INNER JOIN dbo.Rol r ON r.IdRol = u.IdRol
    WHERE u.Email = LTRIM(RTRIM(@Email));
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Usuario_Listar
    @Texto       NVARCHAR(120) = NULL,
    @IdRol       INT           = NULL,
    @SoloActivos BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.IdUsuario,
        u.Nombres,
        u.Apellidos,
        u.Email,
        u.IdRol,
        r.Nombre AS NombreRol,
        u.Estado,
        u.FechaCreacion
    FROM dbo.Usuario u
    INNER JOIN dbo.Rol r ON r.IdRol = u.IdRol
    WHERE (@Texto IS NULL OR u.Nombres LIKE N'%' + @Texto + N'%' OR u.Apellidos LIKE N'%' + @Texto + N'%' OR u.Email LIKE N'%' + @Texto + N'%')
      AND (@IdRol IS NULL OR u.IdRol = @IdRol)
      AND (@SoloActivos IS NULL OR u.Estado = @SoloActivos)
    ORDER BY u.IdUsuario DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Usuario_ObtenerPorId
    @IdUsuario INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.IdUsuario,
        u.Nombres,
        u.Apellidos,
        u.Email,
        u.IdRol,
        r.Nombre AS NombreRol,
        u.Estado,
        u.FechaCreacion
    FROM dbo.Usuario u
    INNER JOIN dbo.Rol r ON r.IdRol = u.IdRol
    WHERE u.IdUsuario = @IdUsuario;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Usuario_Insertar
    @Nombres           NVARCHAR(80),
    @Apellidos         NVARCHAR(80),
    @Email             NVARCHAR(120),
    @PasswordHash      NVARCHAR(256),
    @IdRol             INT,
    @IdUsuarioGenerado INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = LTRIM(RTRIM(@Email)))
        THROW 50001, N'El correo electrónico ya se encuentra registrado.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Rol WHERE IdRol = @IdRol AND Estado = 1)
        THROW 50002, N'El rol seleccionado no existe o está inactivo.', 1;

    INSERT INTO dbo.Usuario (Nombres, Apellidos, Email, PasswordHash, IdRol, Estado)
    VALUES (LTRIM(RTRIM(@Nombres)), LTRIM(RTRIM(@Apellidos)), LTRIM(RTRIM(@Email)), @PasswordHash, @IdRol, 1);

    SET @IdUsuarioGenerado = SCOPE_IDENTITY();
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Usuario_Actualizar
    @IdUsuario    INT,
    @Nombres      NVARCHAR(80),
    @Apellidos    NVARCHAR(80),
    @Email        NVARCHAR(120),
    @PasswordHash NVARCHAR(256) = NULL,
    @IdRol        INT,
    @Estado       BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE IdUsuario = @IdUsuario)
        THROW 50003, N'El usuario no existe.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = LTRIM(RTRIM(@Email)) AND IdUsuario <> @IdUsuario)
        THROW 50001, N'El correo electrónico pertenece a otro usuario.', 1;

    UPDATE dbo.Usuario
    SET
        Nombres      = LTRIM(RTRIM(@Nombres)),
        Apellidos    = LTRIM(RTRIM(@Apellidos)),
        Email        = LTRIM(RTRIM(@Email)),
        PasswordHash = COALESCE(NULLIF(@PasswordHash, N''), PasswordHash),
        IdRol        = @IdRol,
        Estado       = @Estado
    WHERE IdUsuario = @IdUsuario;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Usuario_CambiarEstado
    @IdUsuario INT,
    @Estado    BIT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Usuario
    SET Estado = @Estado
    WHERE IdUsuario = @IdUsuario;
END
GO

/* ============================================================================
   2. CATÁLOGOS AUXILIARES (ROLES Y CATEGORÍAS)
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_Rol_Listar
AS
BEGIN
    SET NOCOUNT ON;

    SELECT IdRol, Nombre, Estado
    FROM dbo.Rol
    WHERE Estado = 1
    ORDER BY IdRol;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Categoria_Listar
AS
BEGIN
    SET NOCOUNT ON;

    SELECT IdCategoria, Nombre, Descripcion, Estado
    FROM dbo.Categoria
    WHERE Estado = 1
    ORDER BY Nombre;
END
GO

/* ============================================================================
   3. MANTENIMIENTO DE TIPO DE DOCUMENTO (FACTURA, BOLETA, ETC.)
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_TipoDocumento_Listar
    @SoloActivos BIT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT IdTipoDocumento, Codigo, Nombre, AplicaIGV, Estado
    FROM dbo.TipoDocumento
    WHERE (@SoloActivos IS NULL OR Estado = @SoloActivos)
    ORDER BY IdTipoDocumento;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_TipoDocumento_ObtenerPorId
    @IdTipoDocumento INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT IdTipoDocumento, Codigo, Nombre, AplicaIGV, Estado
    FROM dbo.TipoDocumento
    WHERE IdTipoDocumento = @IdTipoDocumento;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_TipoDocumento_Insertar
    @Codigo                   VARCHAR(10),
    @Nombre                   NVARCHAR(60),
    @AplicaIGV                BIT,
    @IdTipoDocumentoGenerado  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.TipoDocumento WHERE Codigo = UPPER(LTRIM(RTRIM(@Codigo))))
        THROW 50004, N'El código de tipo de documento ya existe.', 1;

    INSERT INTO dbo.TipoDocumento (Codigo, Nombre, AplicaIGV, Estado)
    VALUES (UPPER(LTRIM(RTRIM(@Codigo))), LTRIM(RTRIM(@Nombre)), @AplicaIGV, 1);

    SET @IdTipoDocumentoGenerado = SCOPE_IDENTITY();
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_TipoDocumento_Actualizar
    @IdTipoDocumento INT,
    @Codigo          VARCHAR(10),
    @Nombre          NVARCHAR(60),
    @AplicaIGV       BIT,
    @Estado          BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM dbo.TipoDocumento
        WHERE Codigo = UPPER(LTRIM(RTRIM(@Codigo))) AND IdTipoDocumento <> @IdTipoDocumento
    )
        THROW 50004, N'El código pertenece a otro tipo de documento.', 1;

    UPDATE dbo.TipoDocumento
    SET
        Codigo    = UPPER(LTRIM(RTRIM(@Codigo))),
        Nombre    = LTRIM(RTRIM(@Nombre)),
        AplicaIGV = @AplicaIGV,
        Estado    = @Estado
    WHERE IdTipoDocumento = @IdTipoDocumento;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_TipoDocumento_CambiarEstado
    @IdTipoDocumento INT,
    @Estado          BIT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.TipoDocumento
    SET Estado = @Estado
    WHERE IdTipoDocumento = @IdTipoDocumento;
END
GO

/* ============================================================================
   4. MANTENIMIENTO DE PRODUCTOS GAMER (CON INVENTARIO INICIAL AUTOMÁTICO)
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_Producto_Listar
    @Texto       NVARCHAR(150) = NULL,
    @IdCategoria INT           = NULL,
    @SoloActivos BIT           = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.IdProducto,
        p.SKU,
        p.Nombre,
        p.Marca,
        p.Descripcion,
        p.IdCategoria,
        c.Nombre AS NombreCategoria,
        p.PrecioVenta,
        p.ImagenUrl,
        p.Estado,
        p.FechaCreacion,
        ISNULL(i.StockActual, 0) AS StockActual,
        ISNULL(i.StockMinimo, 0) AS StockMinimo,
        i.Ubicacion
    FROM dbo.Producto p
    INNER JOIN dbo.Categoria c ON c.IdCategoria = p.IdCategoria
    LEFT JOIN dbo.Inventario i ON i.IdProducto = p.IdProducto
    WHERE (@Texto IS NULL OR p.SKU LIKE N'%' + @Texto + N'%' OR p.Nombre LIKE N'%' + @Texto + N'%' OR p.Marca LIKE N'%' + @Texto + N'%')
      AND (@IdCategoria IS NULL OR p.IdCategoria = @IdCategoria)
      AND (@SoloActivos IS NULL OR p.Estado = @SoloActivos)
    ORDER BY p.IdProducto DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_ObtenerPorId
    @IdProducto INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.IdProducto,
        p.SKU,
        p.Nombre,
        p.Marca,
        p.Descripcion,
        p.IdCategoria,
        c.Nombre AS NombreCategoria,
        p.PrecioVenta,
        p.ImagenUrl,
        p.Estado,
        p.FechaCreacion,
        ISNULL(i.StockActual, 0) AS StockActual,
        ISNULL(i.StockMinimo, 0) AS StockMinimo,
        i.Ubicacion
    FROM dbo.Producto p
    INNER JOIN dbo.Categoria c ON c.IdCategoria = p.IdCategoria
    LEFT JOIN dbo.Inventario i ON i.IdProducto = p.IdProducto
    WHERE p.IdProducto = @IdProducto;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_Insertar
    @SKU                 VARCHAR(30),
    @Nombre              NVARCHAR(150),
    @Marca               NVARCHAR(80),
    @Descripcion         NVARCHAR(500) = NULL,
    @IdCategoria         INT,
    @PrecioVenta         DECIMAL(10,2),
    @ImagenUrl           NVARCHAR(300) = NULL,
    @StockInicial        INT           = 0,
    @StockMinimo         INT           = 5,
    @Ubicacion           NVARCHAR(80)  = NULL,
    @IdProductoGenerado  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Producto WHERE SKU = UPPER(LTRIM(RTRIM(@SKU))))
        THROW 50005, N'El código SKU ya se encuentra registrado.', 1;

    IF @PrecioVenta < 0 OR @StockInicial < 0 OR @StockMinimo < 0
        THROW 50006, N'El precio y los valores de stock no pueden ser negativos.', 1;

    BEGIN TRY
        BEGIN TRAN;

        INSERT INTO dbo.Producto (SKU, Nombre, Marca, Descripcion, IdCategoria, PrecioVenta, ImagenUrl, Estado)
        VALUES (
            UPPER(LTRIM(RTRIM(@SKU))),
            LTRIM(RTRIM(@Nombre)),
            LTRIM(RTRIM(@Marca)),
            @Descripcion,
            @IdCategoria,
            @PrecioVenta,
            @ImagenUrl,
            1
        );

        SET @IdProductoGenerado = SCOPE_IDENTITY();

        INSERT INTO dbo.Inventario (IdProducto, StockActual, StockMinimo, Ubicacion)
        VALUES (@IdProductoGenerado, @StockInicial, @StockMinimo, @Ubicacion);

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_Actualizar
    @IdProducto  INT,
    @SKU         VARCHAR(30),
    @Nombre      NVARCHAR(150),
    @Marca       NVARCHAR(80),
    @Descripcion NVARCHAR(500) = NULL,
    @IdCategoria INT,
    @PrecioVenta DECIMAL(10,2),
    @ImagenUrl   NVARCHAR(300) = NULL,
    @Estado      BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Producto WHERE IdProducto = @IdProducto)
        THROW 50007, N'El producto especificado no existe.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Producto WHERE SKU = UPPER(LTRIM(RTRIM(@SKU))) AND IdProducto <> @IdProducto)
        THROW 50005, N'El código SKU pertenece a otro producto.', 1;

    UPDATE dbo.Producto
    SET
        SKU         = UPPER(LTRIM(RTRIM(@SKU))),
        Nombre      = LTRIM(RTRIM(@Nombre)),
        Marca       = LTRIM(RTRIM(@Marca)),
        Descripcion = @Descripcion,
        IdCategoria = @IdCategoria,
        PrecioVenta = @PrecioVenta,
        ImagenUrl   = @ImagenUrl,
        Estado      = @Estado
    WHERE IdProducto = @IdProducto;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_CambiarEstado
    @IdProducto INT,
    @Estado     BIT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Producto
    SET Estado = @Estado
    WHERE IdProducto = @IdProducto;
    IF @@ROWCOUNT = 0 THROW 50007, N'El producto especificado no existe.', 1;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Producto_Eliminar
    @IdProducto INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Producto WHERE IdProducto = @IdProducto)
        THROW 50007, N'El producto especificado no existe.', 1;

    IF EXISTS (SELECT 1 FROM dbo.DetalleDocumento WHERE IdProducto = @IdProducto)
       OR EXISTS (SELECT 1 FROM dbo.RegistroProducto WHERE IdProducto = @IdProducto)
       OR EXISTS (SELECT 1 FROM dbo.Egresos WHERE IdProducto = @IdProducto)
        THROW 50016, N'No se puede eliminar el producto porque tiene documentos o movimientos de kardex registrados. Puede desactivarlo en su lugar.', 1;

    BEGIN TRY
        BEGIN TRAN;

        DELETE FROM dbo.Inventario WHERE IdProducto = @IdProducto;
        DELETE FROM dbo.Producto WHERE IdProducto = @IdProducto;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO

/* ============================================================================
   5. CONSULTA Y CONFIGURACIÓN DE INVENTARIO
   ============================================================================ */

CREATE OR ALTER PROCEDURE dbo.usp_Inventario_Listar
    @Texto         NVARCHAR(150) = NULL,
    @IdCategoria   INT           = NULL,
    @SoloStockBajo BIT           = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        i.IdInventario,
        i.IdProducto,
        p.SKU,
        p.Nombre AS NombreProducto,
        p.Marca,
        p.IdCategoria,
        c.Nombre AS NombreCategoria,
        p.PrecioVenta,
        i.StockActual,
        i.StockMinimo,
        i.Ubicacion,
        i.FechaActualizacion,
        CASE
            WHEN i.StockActual = 0 THEN N'AGOTADO'
            WHEN i.StockActual <= i.StockMinimo THEN N'BAJO'
            ELSE N'NORMAL'
        END AS EstadoStock
    FROM dbo.Inventario i
    INNER JOIN dbo.Producto p ON p.IdProducto = i.IdProducto
    INNER JOIN dbo.Categoria c ON c.IdCategoria = p.IdCategoria
    WHERE p.Estado = 1
      AND (@Texto IS NULL OR p.SKU LIKE N'%' + @Texto + N'%' OR p.Nombre LIKE N'%' + @Texto + N'%' OR p.Marca LIKE N'%' + @Texto + N'%')
      AND (@IdCategoria IS NULL OR p.IdCategoria = @IdCategoria)
      AND (@SoloStockBajo = 0 OR i.StockActual <= i.StockMinimo)
    ORDER BY
        CASE WHEN i.StockActual = 0 THEN 0 WHEN i.StockActual <= i.StockMinimo THEN 1 ELSE 2 END,
        p.Nombre;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Inventario_ActualizarMinimoUbicacion
    @IdInventario INT,
    @StockMinimo  INT,
    @Ubicacion    NVARCHAR(80) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @StockMinimo < 0
        THROW 50008, N'El stock mínimo no puede ser negativo.', 1;

    UPDATE dbo.Inventario
    SET
        StockMinimo        = @StockMinimo,
        Ubicacion          = @Ubicacion,
        FechaActualizacion = SYSDATETIME()
    WHERE IdInventario = @IdInventario;
    IF @@ROWCOUNT = 0 THROW 50007, N'El registro de inventario no existe.', 1;
END
GO

PRINT N'03_StoredProcedures_CRUD.sql ejecutado correctamente.';
GO

/* ============================================================================
   Proyecto: Sistema de Inventario de Productos Gamer (ASP.NET Core MVC .NET 10)
   Script:   04_StoredProcedures_Transacciones.sql
   Descripción: Tipo tabla TVP_DetalleDocumento y procedimientos almacenados
                transaccionales para Ingresos con subida de factura, Carrito de
                Compras / Egresos con validación de stock y gestión de documentos.
   ============================================================================ */

USE BD_GamerInventory;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ============================================================================
   1. TABLE-VALUED PARAMETER (TVP) PARA DETALLES DE DOCUMENTO
   ============================================================================ */
-- Conservar el tipo existente y los procedimientos que lo utilizan.
IF TYPE_ID(N'dbo.TVP_DetalleDocumento') IS NULL
BEGIN
    EXEC sys.sp_executesql N'CREATE TYPE dbo.TVP_DetalleDocumento AS TABLE (
        IdProducto    INT           NOT NULL,
        Cantidad      INT           NOT NULL,
        MontoUnitario DECIMAL(10,2) NOT NULL
    );';
END
GO

/* ============================================================================
   2. REGISTRAR INGRESO DE PRODUCTOS + DOCUMENTO + SUBIDA DE FACTURA/BOLETA
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.usp_Ingreso_RegistrarConDocumento
    @IdTipoDocumento      INT,
    @Serie                VARCHAR(10),
    @Numero               VARCHAR(20),
    @FechaEmision         DATE,
    @RucDni               VARCHAR(15),
    @RazonSocial          NVARCHAR(150),
    @RutaArchivo          NVARCHAR(300) = NULL,
    @NombreArchivo        NVARCHAR(200) = NULL,
    @Observacion          NVARCHAR(250) = NULL,
    @IdUsuario            INT,
    @Detalles             dbo.TVP_DetalleDocumento READONLY,
    @IdDocumentoGenerado  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM @Detalles)
        THROW 50009, N'Debe agregar al menos un producto al detalle del ingreso.', 1;

    IF EXISTS (SELECT IdProducto FROM @Detalles GROUP BY IdProducto HAVING COUNT(*) > 1)
        THROW 50011, N'No se permiten productos repetidos en un mismo documento.', 1;

    IF EXISTS (SELECT 1 FROM @Detalles WHERE Cantidad <= 0 OR MontoUnitario < 0)
        THROW 50011, N'Todos los ítems deben tener cantidad mayor a cero y monto unitario válido.', 1;

    IF EXISTS (
        SELECT 1
        FROM @Detalles d
        LEFT JOIN dbo.Producto p ON p.IdProducto = d.IdProducto
        WHERE p.IdProducto IS NULL OR p.Estado = 0
    )
        THROW 50012, N'Uno o más productos del detalle no existen o están inactivos.', 1;

    DECLARE @AplicaIGV BIT;
    SELECT @AplicaIGV = AplicaIGV
    FROM dbo.TipoDocumento
    WHERE IdTipoDocumento = @IdTipoDocumento AND Estado = 1;

    IF @AplicaIGV IS NULL
        THROW 50013, N'El tipo de documento seleccionado no existe o está inactivo.', 1;

    SET @Serie  = UPPER(LTRIM(RTRIM(@Serie)));
    SET @Numero = LTRIM(RTRIM(@Numero));

    IF EXISTS (
        SELECT 1 FROM dbo.Documento
        WHERE IdTipoDocumento = @IdTipoDocumento AND Serie = @Serie AND Numero = @Numero
    )
        THROW 50014, N'Ya existe un documento registrado con ese tipo, serie y número.', 1;

    DECLARE @SubTotal   DECIMAL(12,2);
    DECLARE @IGV        DECIMAL(12,2);
    DECLARE @MontoTotal DECIMAL(12,2);

    SELECT @SubTotal = SUM(CAST(Cantidad * MontoUnitario AS DECIMAL(12,2)))
    FROM @Detalles;

    SET @IGV        = CASE WHEN @AplicaIGV = 1 THEN ROUND(@SubTotal * 0.18, 2) ELSE 0.00 END;
    SET @MontoTotal = @SubTotal + @IGV;

    BEGIN TRY
        BEGIN TRAN;

        IF EXISTS (
            SELECT 1 FROM @Detalles d
            LEFT JOIN dbo.Producto p WITH (UPDLOCK, HOLDLOCK) ON p.IdProducto = d.IdProducto
            LEFT JOIN dbo.Inventario i WITH (UPDLOCK, HOLDLOCK) ON i.IdProducto = d.IdProducto
            WHERE p.IdProducto IS NULL OR p.Estado = 0 OR i.IdInventario IS NULL
        )
            THROW 50012, N'Hay productos inexistentes, inactivos o sin inventario.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.TipoDocumento WITH (UPDLOCK, HOLDLOCK)
                       WHERE IdTipoDocumento = @IdTipoDocumento AND Estado = 1 AND AplicaIGV = @AplicaIGV)
            THROW 50013, N'El tipo de documento cambió o dejó de estar activo. Revise los datos.', 1;

        INSERT INTO dbo.Documento (
            IdTipoDocumento, TipoOperacion, Serie, Numero, FechaEmision,
            RucDni, RazonSocial, SubTotal, IGV, MontoTotal,
            RutaArchivo, NombreArchivo, IdUsuario, Estado
        )
        VALUES (
            @IdTipoDocumento, 'INGRESO', @Serie, @Numero, @FechaEmision,
            LTRIM(RTRIM(@RucDni)), LTRIM(RTRIM(@RazonSocial)), @SubTotal, @IGV, @MontoTotal,
            @RutaArchivo, @NombreArchivo, @IdUsuario, 1
        );

        SET @IdDocumentoGenerado = SCOPE_IDENTITY();

        INSERT INTO dbo.DetalleDocumento (IdDocumento, IdProducto, Cantidad, MontoUnitario)
        SELECT @IdDocumentoGenerado, IdProducto, Cantidad, MontoUnitario
        FROM @Detalles;

        INSERT INTO dbo.RegistroProducto (
            IdProducto, IdDocumento, CantidadIngresada, CostoUnitario, FechaIngreso, Observacion, IdUsuario
        )
        SELECT
            IdProducto,
            @IdDocumentoGenerado,
            Cantidad,
            MontoUnitario,
            SYSDATETIME(),
            COALESCE(NULLIF(LTRIM(RTRIM(@Observacion)), N''), N'Ingreso registrado con ' + @Serie + N'-' + @Numero),
            @IdUsuario
        FROM @Detalles;

        UPDATE i
        SET
            i.StockActual        = i.StockActual + agg.TotalCantidad,
            i.FechaActualizacion = SYSDATETIME()
        FROM dbo.Inventario i
        INNER JOIN (
            SELECT IdProducto, SUM(Cantidad) AS TotalCantidad
            FROM @Detalles
            GROUP BY IdProducto
        ) agg ON agg.IdProducto = i.IdProducto;

        COMMIT TRAN;

        SELECT
            @IdDocumentoGenerado AS IdDocumento,
            @SubTotal            AS SubTotal,
            @IGV                 AS IGV,
            @MontoTotal          AS MontoTotal;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO

/* ============================================================================
   3. REGISTRAR CARRITO DE COMPRAS / EGRESOS CON VALIDACIÓN ATÓMICA DE STOCK
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.usp_Egreso_RegistrarCarritoConDocumento
    @IdTipoDocumento      INT,
    @Serie                VARCHAR(10),
    @Numero               VARCHAR(20),
    @FechaEmision         DATE,
    @RucDni               VARCHAR(15),
    @RazonSocial          NVARCHAR(150),
    @RutaArchivo          NVARCHAR(300) = NULL,
    @NombreArchivo        NVARCHAR(200) = NULL,
    @Motivo               NVARCHAR(50)  = N'Venta',
    @IdUsuario            INT,
    @Detalles             dbo.TVP_DetalleDocumento READONLY,
    @IdDocumentoGenerado  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM @Detalles)
        THROW 50009, N'El carrito no contiene productos para procesar.', 1;

    IF EXISTS (SELECT IdProducto FROM @Detalles GROUP BY IdProducto HAVING COUNT(*) > 1)
        THROW 50011, N'No se permiten productos repetidos en un mismo documento.', 1;

    IF EXISTS (SELECT 1 FROM @Detalles WHERE Cantidad <= 0 OR MontoUnitario < 0)
        THROW 50011, N'Todos los productos del carrito deben tener cantidad mayor a cero y monto válido.', 1;

    DECLARE @AplicaIGV BIT;
    SELECT @AplicaIGV = AplicaIGV
    FROM dbo.TipoDocumento
    WHERE IdTipoDocumento = @IdTipoDocumento AND Estado = 1;

    IF @AplicaIGV IS NULL
        THROW 50013, N'El tipo de documento seleccionado no existe o está inactivo.', 1;

    SET @Serie  = UPPER(LTRIM(RTRIM(@Serie)));
    SET @Numero = LTRIM(RTRIM(@Numero));

    IF EXISTS (
        SELECT 1 FROM dbo.Documento
        WHERE IdTipoDocumento = @IdTipoDocumento AND Serie = @Serie AND Numero = @Numero
    )
        THROW 50014, N'Ya existe un comprobante registrado con ese tipo, serie y número.', 1;

    DECLARE @SubTotal   DECIMAL(12,2);
    DECLARE @IGV        DECIMAL(12,2);
    DECLARE @MontoTotal DECIMAL(12,2);

    SELECT @SubTotal = SUM(CAST(Cantidad * MontoUnitario AS DECIMAL(12,2)))
    FROM @Detalles;

    SET @IGV        = CASE WHEN @AplicaIGV = 1 THEN ROUND(@SubTotal * 0.18, 2) ELSE 0.00 END;
    SET @MontoTotal = @SubTotal + @IGV;

    BEGIN TRY
        BEGIN TRAN;

        IF EXISTS (
            SELECT 1 FROM @Detalles d
            LEFT JOIN dbo.Producto p WITH (UPDLOCK, HOLDLOCK) ON p.IdProducto = d.IdProducto
            LEFT JOIN dbo.Inventario i WITH (UPDLOCK, HOLDLOCK) ON i.IdProducto = d.IdProducto
            WHERE p.IdProducto IS NULL OR p.Estado = 0 OR i.IdInventario IS NULL
        )
            THROW 50012, N'Hay productos inexistentes, inactivos o sin inventario.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.TipoDocumento WITH (UPDLOCK, HOLDLOCK)
                       WHERE IdTipoDocumento = @IdTipoDocumento AND Estado = 1 AND AplicaIGV = @AplicaIGV)
            THROW 50013, N'El tipo de documento cambió o dejó de estar activo. Revise los datos.', 1;

        -- Bloqueo de filas en Inventario y verificación atómica de stock disponible
        DECLARE @ProductoSinStock NVARCHAR(200);

        SELECT TOP 1
            @ProductoSinStock = p.Nombre + N' (SKU: ' + p.SKU + N', Disponible: '
                              + CAST(ISNULL(i.StockActual, 0) AS NVARCHAR(20))
                              + N', Solicitado: ' + CAST(agg.TotalSolicitado AS NVARCHAR(20)) + N')'
        FROM (
            SELECT IdProducto, SUM(Cantidad) AS TotalSolicitado
            FROM @Detalles
            GROUP BY IdProducto
        ) agg
        INNER JOIN dbo.Producto p ON p.IdProducto = agg.IdProducto
        LEFT JOIN dbo.Inventario i WITH (UPDLOCK, ROWLOCK) ON i.IdProducto = agg.IdProducto
        WHERE p.Estado = 0
           OR i.IdInventario IS NULL
           OR i.StockActual < agg.TotalSolicitado;

        IF @ProductoSinStock IS NOT NULL
        BEGIN
            DECLARE @MsgStock NVARCHAR(400) = N'Stock insuficiente o producto inactivo: ' + @ProductoSinStock;
            THROW 50010, @MsgStock, 1;
        END

        INSERT INTO dbo.Documento (
            IdTipoDocumento, TipoOperacion, Serie, Numero, FechaEmision,
            RucDni, RazonSocial, SubTotal, IGV, MontoTotal,
            RutaArchivo, NombreArchivo, IdUsuario, Estado
        )
        VALUES (
            @IdTipoDocumento, 'EGRESO', @Serie, @Numero, @FechaEmision,
            LTRIM(RTRIM(@RucDni)), LTRIM(RTRIM(@RazonSocial)), @SubTotal, @IGV, @MontoTotal,
            @RutaArchivo, @NombreArchivo, @IdUsuario, 1
        );

        SET @IdDocumentoGenerado = SCOPE_IDENTITY();

        INSERT INTO dbo.DetalleDocumento (IdDocumento, IdProducto, Cantidad, MontoUnitario)
        SELECT @IdDocumentoGenerado, IdProducto, Cantidad, MontoUnitario
        FROM @Detalles;

        INSERT INTO dbo.Egresos (
            IdProducto, IdDocumento, CantidadSalida, PrecioUnitario, Motivo, FechaEgreso, IdUsuario
        )
        SELECT
            IdProducto,
            @IdDocumentoGenerado,
            Cantidad,
            MontoUnitario,
            COALESCE(NULLIF(LTRIM(RTRIM(@Motivo)), N''), N'Venta'),
            SYSDATETIME(),
            @IdUsuario
        FROM @Detalles;

        UPDATE i
        SET
            i.StockActual        = i.StockActual - agg.TotalSolicitado,
            i.FechaActualizacion = SYSDATETIME()
        FROM dbo.Inventario i
        INNER JOIN (
            SELECT IdProducto, SUM(Cantidad) AS TotalSolicitado
            FROM @Detalles
            GROUP BY IdProducto
        ) agg ON agg.IdProducto = i.IdProducto;

        COMMIT TRAN;

        SELECT
            @IdDocumentoGenerado AS IdDocumento,
            @SubTotal            AS SubTotal,
            @IGV                 AS IGV,
            @MontoTotal          AS MontoTotal;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END
GO

/* ============================================================================
   4. CONSULTAR DOCUMENTO COMPLETO (CABECERA + DETALLE) Y ACTUALIZAR ARCHIVO
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.usp_Documento_ObtenerConDetalle
    @IdDocumento INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Result Set 1: Cabecera del documento
    SELECT
        d.IdDocumento,
        d.IdTipoDocumento,
        td.Codigo AS CodigoTipoDocumento,
        td.Nombre AS NombreTipoDocumento,
        d.TipoOperacion,
        d.Serie,
        d.Numero,
        d.FechaEmision,
        d.RucDni,
        d.RazonSocial,
        d.SubTotal,
        d.IGV,
        d.MontoTotal,
        d.RutaArchivo,
        d.NombreArchivo,
        d.IdUsuario,
        u.Nombres + N' ' + u.Apellidos AS NombreUsuario,
        d.FechaRegistro,
        d.Estado
    FROM dbo.Documento d
    INNER JOIN dbo.TipoDocumento td ON td.IdTipoDocumento = d.IdTipoDocumento
    INNER JOIN dbo.Usuario u ON u.IdUsuario = d.IdUsuario
    WHERE d.IdDocumento = @IdDocumento;

    -- Result Set 2: Detalle del documento con monto unitario
    SELECT
        dd.IdDetalleDocumento,
        dd.IdDocumento,
        dd.IdProducto,
        p.SKU,
        p.Nombre AS NombreProducto,
        p.Marca,
        c.Nombre AS NombreCategoria,
        dd.Cantidad,
        dd.MontoUnitario,
        dd.SubTotal
    FROM dbo.DetalleDocumento dd
    INNER JOIN dbo.Producto p ON p.IdProducto = dd.IdProducto
    INNER JOIN dbo.Categoria c ON c.IdCategoria = p.IdCategoria
    WHERE dd.IdDocumento = @IdDocumento
    ORDER BY dd.IdDetalleDocumento;
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_Documento_ActualizarArchivo
    @IdDocumento   INT,
    @RutaArchivo   NVARCHAR(300),
    @NombreArchivo NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Documento WHERE IdDocumento = @IdDocumento)
        THROW 50015, N'El documento especificado no existe.', 1;

    UPDATE dbo.Documento
    SET
        RutaArchivo   = @RutaArchivo,
        NombreArchivo = @NombreArchivo
    WHERE IdDocumento = @IdDocumento;
END
GO

PRINT N'04_StoredProcedures_Transacciones.sql ejecutado correctamente.';
GO

/* ============================================================================
   Proyecto: Sistema de Inventario de Productos Gamer (ASP.NET Core MVC .NET 10)
   Script:   05_StoredProcedures_Reportes.sql
   Descripción: Reportes con filtros combinables y paginación real en SQL Server
                (OFFSET / FETCH NEXT) + resumen de KPIs para el Dashboard.
   ============================================================================ */

USE BD_GamerInventory;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ============================================================================
   1. REPORTE DE INVENTARIO CON FILTROS Y PAGINACIÓN
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.usp_Reporte_InventarioPaginado
    @Texto       NVARCHAR(150) = NULL,
    @IdCategoria INT           = NULL,
    @EstadoStock VARCHAR(20)   = 'TODOS', -- 'TODOS' | 'BAJO' | 'AGOTADO' | 'NORMAL'
    @PageNumber  INT           = 1,
    @PageSize    INT           = 10
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber < 1 SET @PageNumber = 1;
    IF @PageSize < 1 SET @PageSize = 10;

    IF @PageNumber > 1000000 SET @PageNumber = 1000000;
    IF @PageSize > 100 SET @PageSize = 100;
    DECLARE @Offset BIGINT = (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    ;WITH InventarioFiltrado AS (
        SELECT
            i.IdInventario,
            p.IdProducto,
            p.SKU,
            p.Nombre AS NombreProducto,
            p.Marca,
            p.IdCategoria,
            c.Nombre AS NombreCategoria,
            p.PrecioVenta,
            i.StockActual,
            i.StockMinimo,
            i.Ubicacion,
            i.FechaActualizacion,
            CAST(i.StockActual * p.PrecioVenta AS DECIMAL(14,2)) AS ValorizacionVenta,
            CASE
                WHEN i.StockActual = 0 THEN 'AGOTADO'
                WHEN i.StockActual <= i.StockMinimo THEN 'BAJO'
                ELSE 'NORMAL'
            END AS EstadoStock
        FROM dbo.Inventario i
        INNER JOIN dbo.Producto p ON p.IdProducto = i.IdProducto
        INNER JOIN dbo.Categoria c ON c.IdCategoria = p.IdCategoria
        WHERE p.Estado = 1
          AND (@Texto IS NULL OR p.SKU LIKE N'%' + @Texto + N'%' OR p.Nombre LIKE N'%' + @Texto + N'%' OR p.Marca LIKE N'%' + @Texto + N'%')
          AND (@IdCategoria IS NULL OR p.IdCategoria = @IdCategoria)
    )
    SELECT
        *,
        COUNT(*) OVER() AS TotalRegistros
    FROM InventarioFiltrado
    WHERE (@EstadoStock = 'TODOS' OR EstadoStock = @EstadoStock)
    ORDER BY
        CASE WHEN EstadoStock = 'AGOTADO' THEN 0 WHEN EstadoStock = 'BAJO' THEN 1 ELSE 2 END,
        NombreProducto, IdProducto
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* ============================================================================
   2. REPORTE DE DOCUMENTOS (FACTURAS / BOLETAS) CON FILTROS Y PAGINACIÓN
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.usp_Reporte_DocumentosPaginado
    @IdTipoDocumento INT          = NULL,
    @TipoOperacion   VARCHAR(10)  = NULL, -- 'INGRESO' | 'EGRESO' | NULL
    @FechaInicio     DATE         = NULL,
    @FechaFin        DATE         = NULL,
    @SerieNumero     NVARCHAR(40) = NULL,
    @PageNumber      INT          = 1,
    @PageSize        INT          = 10
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber < 1 SET @PageNumber = 1;
    IF @PageSize < 1 SET @PageSize = 10;

    IF @PageNumber > 1000000 SET @PageNumber = 1000000;
    IF @PageSize > 100 SET @PageSize = 100;
    DECLARE @Offset BIGINT = (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    SELECT
        d.IdDocumento,
        d.IdTipoDocumento,
        td.Codigo AS CodigoTipoDocumento,
        td.Nombre AS NombreTipoDocumento,
        d.TipoOperacion,
        d.Serie,
        d.Numero,
        d.Serie + N'-' + d.Numero AS NumeroCompleto,
        d.FechaEmision,
        d.RucDni,
        d.RazonSocial,
        d.SubTotal,
        d.IGV,
        d.MontoTotal,
        d.RutaArchivo,
        d.NombreArchivo,
        u.Nombres + N' ' + u.Apellidos AS NombreUsuario,
        (SELECT COUNT(*) FROM dbo.DetalleDocumento dd WHERE dd.IdDocumento = d.IdDocumento) AS TotalItems,
        COUNT(*) OVER() AS TotalRegistros
    FROM dbo.Documento d
    INNER JOIN dbo.TipoDocumento td ON td.IdTipoDocumento = d.IdTipoDocumento
    INNER JOIN dbo.Usuario u ON u.IdUsuario = d.IdUsuario
    WHERE d.Estado = 1
      AND (@IdTipoDocumento IS NULL OR d.IdTipoDocumento = @IdTipoDocumento)
      AND (@TipoOperacion IS NULL OR d.TipoOperacion = @TipoOperacion)
      AND (@FechaInicio IS NULL OR d.FechaEmision >= @FechaInicio)
      AND (@FechaFin IS NULL OR d.FechaEmision <= @FechaFin)
      AND (
          @SerieNumero IS NULL
          OR (d.Serie + N'-' + d.Numero) LIKE N'%' + @SerieNumero + N'%'
          OR d.RucDni LIKE N'%' + @SerieNumero + N'%'
          OR d.RazonSocial LIKE N'%' + @SerieNumero + N'%'
      )
    ORDER BY d.FechaEmision DESC, d.IdDocumento DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* ============================================================================
   3. REPORTE DE KARDEX (INGRESOS + EGRESOS) CON FILTROS Y PAGINACIÓN
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.usp_Reporte_KardexMovimientosPaginado
    @IdProducto     INT         = NULL,
    @TipoMovimiento VARCHAR(10) = 'TODOS', -- 'TODOS' | 'INGRESO' | 'EGRESO'
    @FechaInicio    DATE        = NULL,
    @FechaFin       DATE        = NULL,
    @PageNumber     INT         = 1,
    @PageSize       INT         = 10
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber < 1 SET @PageNumber = 1;
    IF @PageSize < 1 SET @PageSize = 10;

    IF @PageNumber > 1000000 SET @PageNumber = 1000000;
    IF @PageSize > 100 SET @PageSize = 100;
    DECLARE @Offset BIGINT = (CAST(@PageNumber AS BIGINT) - 1) * @PageSize;

    ;WITH Movimientos AS (
        SELECT
            rp.IdRegistro AS IdMovimiento,
            'INGRESO'     AS TipoMovimiento,
            rp.FechaIngreso AS FechaMovimiento,
            rp.IdProducto,
            p.SKU,
            p.Nombre AS NombreProducto,
            rp.CantidadIngresada AS Cantidad,
            rp.CostoUnitario     AS MontoUnitario,
            CAST(rp.CantidadIngresada * rp.CostoUnitario AS DECIMAL(12,2)) AS SubTotal,
            rp.IdDocumento,
            CASE WHEN d.IdDocumento IS NOT NULL THEN td.Codigo + N' ' + d.Serie + N'-' + d.Numero ELSE N'Sin documento' END AS Comprobante,
            rp.Observacion AS DetalleMotivo,
            u.Nombres + N' ' + u.Apellidos AS NombreUsuario
        FROM dbo.RegistroProducto rp
        INNER JOIN dbo.Producto p ON p.IdProducto = rp.IdProducto
        INNER JOIN dbo.Usuario u ON u.IdUsuario = rp.IdUsuario
        LEFT JOIN dbo.Documento d ON d.IdDocumento = rp.IdDocumento
        LEFT JOIN dbo.TipoDocumento td ON td.IdTipoDocumento = d.IdTipoDocumento

        UNION ALL

        SELECT
            e.IdEgreso   AS IdMovimiento,
            'EGRESO'     AS TipoMovimiento,
            e.FechaEgreso AS FechaMovimiento,
            e.IdProducto,
            p.SKU,
            p.Nombre AS NombreProducto,
            e.CantidadSalida AS Cantidad,
            e.PrecioUnitario AS MontoUnitario,
            CAST(e.CantidadSalida * e.PrecioUnitario AS DECIMAL(12,2)) AS SubTotal,
            e.IdDocumento,
            CASE WHEN d.IdDocumento IS NOT NULL THEN td.Codigo + N' ' + d.Serie + N'-' + d.Numero ELSE N'Sin documento' END AS Comprobante,
            e.Motivo AS DetalleMotivo,
            u.Nombres + N' ' + u.Apellidos AS NombreUsuario
        FROM dbo.Egresos e
        INNER JOIN dbo.Producto p ON p.IdProducto = e.IdProducto
        INNER JOIN dbo.Usuario u ON u.IdUsuario = e.IdUsuario
        LEFT JOIN dbo.Documento d ON d.IdDocumento = e.IdDocumento
        LEFT JOIN dbo.TipoDocumento td ON td.IdTipoDocumento = d.IdTipoDocumento
    )
    SELECT
        *,
        COUNT(*) OVER() AS TotalRegistros
    FROM Movimientos
    WHERE (@IdProducto IS NULL OR IdProducto = @IdProducto)
      AND (@TipoMovimiento = 'TODOS' OR TipoMovimiento = @TipoMovimiento)
      AND (@FechaInicio IS NULL OR FechaMovimiento >= CAST(@FechaInicio AS DATETIME2(0)))
      AND (@FechaFin IS NULL OR FechaMovimiento < DATEADD(DAY, 1, CAST(@FechaFin AS DATETIME2(0))))
    ORDER BY FechaMovimiento DESC, TipoMovimiento, IdMovimiento DESC
    OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END
GO

/* ============================================================================
   4. RESUMEN PARA DASHBOARD PRINCIPAL
   ============================================================================ */
CREATE OR ALTER PROCEDURE dbo.usp_Dashboard_Resumen
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @InicioMes DATE = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);

    -- Result Set 1: KPIs principales
    SELECT
        (SELECT COUNT(*) FROM dbo.Producto WHERE Estado = 1) AS TotalProductosActivos,
        (SELECT COUNT(*) FROM dbo.Inventario i INNER JOIN dbo.Producto p ON p.IdProducto = i.IdProducto WHERE p.Estado = 1 AND i.StockActual > 0 AND i.StockActual <= i.StockMinimo) AS ProductosStockBajo,
        (SELECT COUNT(*) FROM dbo.Inventario i INNER JOIN dbo.Producto p ON p.IdProducto = i.IdProducto WHERE p.Estado = 1 AND i.StockActual = 0) AS ProductosAgotados,
        (SELECT ISNULL(SUM(CAST(i.StockActual * p.PrecioVenta AS DECIMAL(14,2))), 0) FROM dbo.Inventario i INNER JOIN dbo.Producto p ON p.IdProducto = i.IdProducto WHERE p.Estado = 1) AS ValorInventarioVenta,
        (SELECT ISNULL(SUM(MontoTotal), 0) FROM dbo.Documento WHERE Estado = 1 AND TipoOperacion = 'INGRESO' AND FechaEmision >= @InicioMes) AS IngresosMesActual,
        (SELECT ISNULL(SUM(MontoTotal), 0) FROM dbo.Documento WHERE Estado = 1 AND TipoOperacion = 'EGRESO' AND FechaEmision >= @InicioMes) AS EgresosMesActual,
        (SELECT COUNT(*) FROM dbo.Documento WHERE Estado = 1 AND FechaEmision >= @InicioMes) AS TotalDocumentosMes;

    -- Result Set 2: Últimos 5 documentos registrados
    SELECT TOP 5
        d.IdDocumento,
        td.Codigo + N' ' + d.Serie + N'-' + d.Numero AS NumeroCompleto,
        d.TipoOperacion,
        d.FechaEmision,
        d.RazonSocial,
        d.MontoTotal,
        d.RutaArchivo
    FROM dbo.Documento d
    INNER JOIN dbo.TipoDocumento td ON td.IdTipoDocumento = d.IdTipoDocumento
    WHERE d.Estado = 1
    ORDER BY d.IdDocumento DESC;
END
GO

PRINT N'05_StoredProcedures_Reportes.sql ejecutado correctamente.';
GO
