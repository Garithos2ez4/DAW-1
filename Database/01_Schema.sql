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
