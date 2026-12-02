using System.Data;
using GamerInventory.Web.Models.Entities;
using GamerInventory.Web.Models.ViewModels;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Data.Repositories;

public class DocumentoTransaccionRepository
{
    private readonly IDbConnectionFactory _connectionFactory;

    public DocumentoTransaccionRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<int> RegistrarIngresoConDocumentoAsync(
        int idTipoDocumento,
        string serie,
        string numero,
        DateTime fechaEmision,
        string rucDni,
        string razonSocial,
        string? rutaArchivo,
        string? nombreArchivo,
        string? observacion,
        int idUsuario,
        IEnumerable<DetalleLineaInput> detalles)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Ingreso_RegistrarConDocumento", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@IdTipoDocumento", SqlDbType.Int).Value = idTipoDocumento;
        cmd.Parameters.Add("@Serie", SqlDbType.VarChar, 10).Value = serie;
        cmd.Parameters.Add("@Numero", SqlDbType.VarChar, 20).Value = numero;
        cmd.Parameters.Add("@FechaEmision", SqlDbType.Date).Value = fechaEmision.Date;
        cmd.Parameters.Add("@RucDni", SqlDbType.VarChar, 15).Value = rucDni;
        cmd.Parameters.Add("@RazonSocial", SqlDbType.NVarChar, 150).Value = razonSocial;
        cmd.Parameters.Add("@RutaArchivo", SqlDbType.NVarChar, 300).Value = string.IsNullOrWhiteSpace(rutaArchivo) ? DBNull.Value : rutaArchivo;
        cmd.Parameters.Add("@NombreArchivo", SqlDbType.NVarChar, 200).Value = string.IsNullOrWhiteSpace(nombreArchivo) ? DBNull.Value : nombreArchivo;
        cmd.Parameters.Add("@Observacion", SqlDbType.NVarChar, 250).Value = string.IsNullOrWhiteSpace(observacion) ? DBNull.Value : observacion;
        cmd.Parameters.Add("@IdUsuario", SqlDbType.Int).Value = idUsuario;

        var tvp = cmd.Parameters.Add("@Detalles", SqlDbType.Structured);
        tvp.TypeName = "dbo.TVP_DetalleDocumento";
        tvp.Value = CrearTablaDetalle(detalles);

        var outId = new SqlParameter("@IdDocumentoGenerado", SqlDbType.Int)
        {
            Direction = ParameterDirection.Output
        };
        cmd.Parameters.Add(outId);

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
        return (int)outId.Value;
    }

    public async Task<int> RegistrarEgresoCarritoConDocumentoAsync(
        int idTipoDocumento,
        string serie,
        string numero,
        DateTime fechaEmision,
        string rucDni,
        string razonSocial,
        string? rutaArchivo,
        string? nombreArchivo,
        string motivo,
        int idUsuario,
        IEnumerable<DetalleLineaInput> detalles)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Egreso_RegistrarCarritoConDocumento", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@IdTipoDocumento", SqlDbType.Int).Value = idTipoDocumento;
        cmd.Parameters.Add("@Serie", SqlDbType.VarChar, 10).Value = serie;
        cmd.Parameters.Add("@Numero", SqlDbType.VarChar, 20).Value = numero;
        cmd.Parameters.Add("@FechaEmision", SqlDbType.Date).Value = fechaEmision.Date;
        cmd.Parameters.Add("@RucDni", SqlDbType.VarChar, 15).Value = rucDni;
        cmd.Parameters.Add("@RazonSocial", SqlDbType.NVarChar, 150).Value = razonSocial;
        cmd.Parameters.Add("@RutaArchivo", SqlDbType.NVarChar, 300).Value = string.IsNullOrWhiteSpace(rutaArchivo) ? DBNull.Value : rutaArchivo;
        cmd.Parameters.Add("@NombreArchivo", SqlDbType.NVarChar, 200).Value = string.IsNullOrWhiteSpace(nombreArchivo) ? DBNull.Value : nombreArchivo;
        cmd.Parameters.Add("@Motivo", SqlDbType.NVarChar, 50).Value = string.IsNullOrWhiteSpace(motivo) ? "Venta" : motivo;
        cmd.Parameters.Add("@IdUsuario", SqlDbType.Int).Value = idUsuario;

        var tvp = cmd.Parameters.Add("@Detalles", SqlDbType.Structured);
        tvp.TypeName = "dbo.TVP_DetalleDocumento";
        tvp.Value = CrearTablaDetalle(detalles);

        var outId = new SqlParameter("@IdDocumentoGenerado", SqlDbType.Int)
        {
            Direction = ParameterDirection.Output
        };
        cmd.Parameters.Add(outId);

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
        return (int)outId.Value;
    }

    public async Task<DocumentoDetalleViewModel?> ObtenerConDetalleAsync(int idDocumento)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Documento_ObtenerConDetalle", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdDocumento", SqlDbType.Int).Value = idDocumento;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();

        if (!await dr.ReadAsync()) return null;

        var ordRuta = dr.GetOrdinal("RutaArchivo");
        var ordNombre = dr.GetOrdinal("NombreArchivo");

        var vm = new DocumentoDetalleViewModel
        {
            Cabecera = new Documento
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
                IdUsuario = dr.GetInt32(dr.GetOrdinal("IdUsuario")),
                NombreUsuario = dr.GetString(dr.GetOrdinal("NombreUsuario")),
                FechaRegistro = dr.GetDateTime(dr.GetOrdinal("FechaRegistro")),
                Estado = dr.GetBoolean(dr.GetOrdinal("Estado"))
            }
        };

        if (await dr.NextResultAsync())
        {
            while (await dr.ReadAsync())
            {
                vm.Detalles.Add(new DetalleDocumento
                {
                    IdDetalleDocumento = dr.GetInt32(dr.GetOrdinal("IdDetalleDocumento")),
                    IdDocumento = dr.GetInt32(dr.GetOrdinal("IdDocumento")),
                    IdProducto = dr.GetInt32(dr.GetOrdinal("IdProducto")),
                    SKU = dr.GetString(dr.GetOrdinal("SKU")),
                    NombreProducto = dr.GetString(dr.GetOrdinal("NombreProducto")),
                    Marca = dr.GetString(dr.GetOrdinal("Marca")),
                    NombreCategoria = dr.GetString(dr.GetOrdinal("NombreCategoria")),
                    Cantidad = dr.GetInt32(dr.GetOrdinal("Cantidad")),
                    MontoUnitario = dr.GetDecimal(dr.GetOrdinal("MontoUnitario")),
                    SubTotal = dr.GetDecimal(dr.GetOrdinal("SubTotal"))
                });
            }
        }

        return vm;
    }

    public async Task ActualizarArchivoAsync(int idDocumento, string rutaArchivo, string nombreArchivo)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Documento_ActualizarArchivo", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdDocumento", SqlDbType.Int).Value = idDocumento;
        cmd.Parameters.Add("@RutaArchivo", SqlDbType.NVarChar, 300).Value = rutaArchivo;
        cmd.Parameters.Add("@NombreArchivo", SqlDbType.NVarChar, 200).Value = nombreArchivo;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    private static DataTable CrearTablaDetalle(IEnumerable<DetalleLineaInput> detalles)
    {
        var dt = new DataTable();
        dt.Columns.Add("IdProducto", typeof(int));
        dt.Columns.Add("Cantidad", typeof(int));
        dt.Columns.Add("MontoUnitario", typeof(decimal));

        foreach (var item in detalles)
        {
            dt.Rows.Add(item.IdProducto, item.Cantidad, item.MontoUnitario);
        }

        return dt;
    }
}
