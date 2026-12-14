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
