using System.Data;
using GamerInventory.Web.Models.Entities;
using GamerInventory.Web.Models.ViewModels;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Data.Repositories;

public class ReporteRepository
{
    private readonly IDbConnectionFactory _connectionFactory;

    public ReporteRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<PaginadoViewModel<InventarioItem>> ObtenerInventarioPaginadoAsync(
        string? texto, int? idCategoria, string estadoStock, int pageNumber, int pageSize)
    {
        pageNumber = Math.Clamp(pageNumber, 1, 1000000);
        pageSize = Math.Clamp(pageSize, 1, 100);
        var resultado = new PaginadoViewModel<InventarioItem>
        {
            PageNumber = pageNumber,
            PageSize = pageSize
        };

        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Reporte_InventarioPaginado", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@Texto", SqlDbType.NVarChar, 150).Value = string.IsNullOrWhiteSpace(texto) ? DBNull.Value : texto.Trim();
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = idCategoria.HasValue ? idCategoria.Value : DBNull.Value;
        cmd.Parameters.Add("@EstadoStock", SqlDbType.VarChar, 20).Value = string.IsNullOrWhiteSpace(estadoStock) ? "TODOS" : estadoStock;
        cmd.Parameters.Add("@PageNumber", SqlDbType.Int).Value = pageNumber;
        cmd.Parameters.Add("@PageSize", SqlDbType.Int).Value = pageSize;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            var ordUbic = dr.GetOrdinal("Ubicacion");
            resultado.TotalRegistros = dr.GetInt32(dr.GetOrdinal("TotalRegistros"));
            resultado.Items.Add(new InventarioItem
            {
                IdInventario = dr.GetInt32(dr.GetOrdinal("IdInventario")),
                IdProducto = dr.GetInt32(dr.GetOrdinal("IdProducto")),
                SKU = dr.GetString(dr.GetOrdinal("SKU")),
                NombreProducto = dr.GetString(dr.GetOrdinal("NombreProducto")),
                Marca = dr.GetString(dr.GetOrdinal("Marca")),
                IdCategoria = dr.GetInt32(dr.GetOrdinal("IdCategoria")),
                NombreCategoria = dr.GetString(dr.GetOrdinal("NombreCategoria")),
                PrecioVenta = dr.GetDecimal(dr.GetOrdinal("PrecioVenta")),
                StockActual = dr.GetInt32(dr.GetOrdinal("StockActual")),
                StockMinimo = dr.GetInt32(dr.GetOrdinal("StockMinimo")),
                Ubicacion = dr.IsDBNull(ordUbic) ? null : dr.GetString(ordUbic),
                FechaActualizacion = dr.GetDateTime(dr.GetOrdinal("FechaActualizacion")),
                ValorizacionVenta = dr.GetDecimal(dr.GetOrdinal("ValorizacionVenta")),
                EstadoStock = dr.GetString(dr.GetOrdinal("EstadoStock"))
            });
        }

        if (resultado.Items.Count == 0 && pageNumber > 1)
            return await ObtenerInventarioPaginadoAsync(texto, idCategoria, estadoStock, 1, pageSize);
        return resultado;
    }

    public async Task<PaginadoViewModel<Documento>> ObtenerDocumentosPaginadoAsync(
        int? idTipoDocumento, string? tipoOperacion, DateTime? fechaInicio, DateTime? fechaFin, string? serieNumero,
        int pageNumber, int pageSize)
    {
        pageNumber = Math.Clamp(pageNumber, 1, 1000000);
        pageSize = Math.Clamp(pageSize, 1, 100);
        var resultado = new PaginadoViewModel<Documento>
        {
            PageNumber = pageNumber,
            PageSize = pageSize
        };

        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Reporte_DocumentosPaginado", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdTipoDocumento", SqlDbType.Int).Value = idTipoDocumento.HasValue ? idTipoDocumento.Value : DBNull.Value;
        cmd.Parameters.Add("@TipoOperacion", SqlDbType.VarChar, 10).Value = string.IsNullOrWhiteSpace(tipoOperacion) ? DBNull.Value : tipoOperacion;
        cmd.Parameters.Add("@FechaInicio", SqlDbType.Date).Value = fechaInicio.HasValue ? fechaInicio.Value.Date : DBNull.Value;
        cmd.Parameters.Add("@FechaFin", SqlDbType.Date).Value = fechaFin.HasValue ? fechaFin.Value.Date : DBNull.Value;
        cmd.Parameters.Add("@SerieNumero", SqlDbType.NVarChar, 40).Value = string.IsNullOrWhiteSpace(serieNumero) ? DBNull.Value : serieNumero.Trim();
        cmd.Parameters.Add("@PageNumber", SqlDbType.Int).Value = pageNumber;
        cmd.Parameters.Add("@PageSize", SqlDbType.Int).Value = pageSize;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            var ordRuta = dr.GetOrdinal("RutaArchivo");
            var ordNombre = dr.GetOrdinal("NombreArchivo");
            resultado.TotalRegistros = dr.GetInt32(dr.GetOrdinal("TotalRegistros"));

            resultado.Items.Add(new Documento
            {
                IdDocumento = dr.GetInt32(dr.GetOrdinal("IdDocumento")),
                IdTipoDocumento = dr.GetInt32(dr.GetOrdinal("IdTipoDocumento")),
                CodigoTipoDocumento = dr.GetString(dr.GetOrdinal("CodigoTipoDocumento")),
                NombreTipoDocumento = dr.GetString(dr.GetOrdinal("NombreTipoDocumento")),
                TipoOperacion = dr.GetString(dr.GetOrdinal("TipoOperacion")),
                Serie = dr.GetString(dr.GetOrdinal("Serie")),
                Numero = dr.GetString(dr.GetOrdinal("Numero")),
                FechaEmision = dr.GetDateTime(dr.GetOrdinal("FechaEmision")),
                RucDni = dr.GetString(dr.GetOrdinal("RucDni")),
                RazonSocial = dr.GetString(dr.GetOrdinal("RazonSocial")),
                SubTotal = dr.GetDecimal(dr.GetOrdinal("SubTotal")),
                IGV = dr.GetDecimal(dr.GetOrdinal("IGV")),
                MontoTotal = dr.GetDecimal(dr.GetOrdinal("MontoTotal")),
                RutaArchivo = dr.IsDBNull(ordRuta) ? null : dr.GetString(ordRuta),
                NombreArchivo = dr.IsDBNull(ordNombre) ? null : dr.GetString(ordNombre),
                NombreUsuario = dr.GetString(dr.GetOrdinal("NombreUsuario")),
                TotalItems = dr.GetInt32(dr.GetOrdinal("TotalItems"))
            });
        }

        if (resultado.Items.Count == 0 && pageNumber > 1)
            return await ObtenerDocumentosPaginadoAsync(idTipoDocumento, tipoOperacion, fechaInicio, fechaFin, serieNumero, 1, pageSize);
        return resultado;
    }

    public async Task<PaginadoViewModel<KardexMovimiento>> ObtenerKardexPaginadoAsync(
        int? idProducto, string tipoMovimiento, DateTime? fechaInicio, DateTime? fechaFin,
        int pageNumber, int pageSize)
    {
        pageNumber = Math.Clamp(pageNumber, 1, 1000000);
        pageSize = Math.Clamp(pageSize, 1, 100);
        var resultado = new PaginadoViewModel<KardexMovimiento>
        {
            PageNumber = pageNumber,
            PageSize = pageSize
        };

        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Reporte_KardexMovimientosPaginado", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = idProducto.HasValue ? idProducto.Value : DBNull.Value;
        cmd.Parameters.Add("@TipoMovimiento", SqlDbType.VarChar, 10).Value = string.IsNullOrWhiteSpace(tipoMovimiento) ? "TODOS" : tipoMovimiento;
        cmd.Parameters.Add("@FechaInicio", SqlDbType.Date).Value = fechaInicio.HasValue ? fechaInicio.Value.Date : DBNull.Value;
        cmd.Parameters.Add("@FechaFin", SqlDbType.Date).Value = fechaFin.HasValue ? fechaFin.Value.Date : DBNull.Value;
        cmd.Parameters.Add("@PageNumber", SqlDbType.Int).Value = pageNumber;
        cmd.Parameters.Add("@PageSize", SqlDbType.Int).Value = pageSize;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            var ordIdDoc = dr.GetOrdinal("IdDocumento");
            var ordDet = dr.GetOrdinal("DetalleMotivo");
            resultado.TotalRegistros = dr.GetInt32(dr.GetOrdinal("TotalRegistros"));

            resultado.Items.Add(new KardexMovimiento
            {
                IdMovimiento = dr.GetInt32(dr.GetOrdinal("IdMovimiento")),
                TipoMovimiento = dr.GetString(dr.GetOrdinal("TipoMovimiento")),
                FechaMovimiento = dr.GetDateTime(dr.GetOrdinal("FechaMovimiento")),
                IdProducto = dr.GetInt32(dr.GetOrdinal("IdProducto")),
                SKU = dr.GetString(dr.GetOrdinal("SKU")),
                NombreProducto = dr.GetString(dr.GetOrdinal("NombreProducto")),
                Cantidad = dr.GetInt32(dr.GetOrdinal("Cantidad")),
                MontoUnitario = dr.GetDecimal(dr.GetOrdinal("MontoUnitario")),
                SubTotal = dr.GetDecimal(dr.GetOrdinal("SubTotal")),
                IdDocumento = dr.IsDBNull(ordIdDoc) ? null : dr.GetInt32(ordIdDoc),
                Comprobante = dr.GetString(dr.GetOrdinal("Comprobante")),
                DetalleMotivo = dr.IsDBNull(ordDet) ? string.Empty : dr.GetString(ordDet),
                NombreUsuario = dr.GetString(dr.GetOrdinal("NombreUsuario"))
            });
        }

        if (resultado.Items.Count == 0 && pageNumber > 1)
            return await ObtenerKardexPaginadoAsync(idProducto, tipoMovimiento, fechaInicio, fechaFin, 1, pageSize);
        return resultado;
    }

    public async Task<DashboardViewModel> ObtenerDashboardResumenAsync()
    {
        var vm = new DashboardViewModel();
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Dashboard_Resumen", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        if (await dr.ReadAsync())
        {
            vm.TotalProductosActivos = dr.GetInt32(dr.GetOrdinal("TotalProductosActivos"));
            vm.ProductosStockBajo = dr.GetInt32(dr.GetOrdinal("ProductosStockBajo"));
            vm.ProductosAgotados = dr.GetInt32(dr.GetOrdinal("ProductosAgotados"));
            vm.ValorInventarioVenta = dr.GetDecimal(dr.GetOrdinal("ValorInventarioVenta"));
            vm.IngresosMesActual = dr.GetDecimal(dr.GetOrdinal("IngresosMesActual"));
            vm.EgresosMesActual = dr.GetDecimal(dr.GetOrdinal("EgresosMesActual"));
            vm.TotalDocumentosMes = dr.GetInt32(dr.GetOrdinal("TotalDocumentosMes"));
        }

        if (await dr.NextResultAsync())
        {
            while (await dr.ReadAsync())
            {
                var ordRuta = dr.GetOrdinal("RutaArchivo");
                vm.UltimosDocumentos.Add(new Documento
                {
                    IdDocumento = dr.GetInt32(dr.GetOrdinal("IdDocumento")),
                    Numero = dr.GetString(dr.GetOrdinal("NumeroCompleto")),
                    TipoOperacion = dr.GetString(dr.GetOrdinal("TipoOperacion")),
                    FechaEmision = dr.GetDateTime(dr.GetOrdinal("FechaEmision")),
                    RazonSocial = dr.GetString(dr.GetOrdinal("RazonSocial")),
                    MontoTotal = dr.GetDecimal(dr.GetOrdinal("MontoTotal")),
                    RutaArchivo = dr.IsDBNull(ordRuta) ? null : dr.GetString(ordRuta)
                });
            }
        }

        return vm;
    }
}
