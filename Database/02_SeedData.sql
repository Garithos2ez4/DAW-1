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
