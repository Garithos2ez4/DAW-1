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
