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
