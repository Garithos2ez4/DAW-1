using System.Data;
using GamerInventory.WebAPI.Models;
using Microsoft.Data.SqlClient;

namespace GamerInventory.WebAPI.Data;

public interface IProductoApiRepository
{
    Task<List<ProductoRespuesta>> ListarAsync(string? texto = null, int? idCategoria = null, bool? soloActivos = null);
    Task<ProductoRespuesta?> ObtenerPorIdAsync(int idProducto);
    Task<int> InsertarAsync(ProductoCrearSolicitud datos);
    Task ActualizarAsync(int idProducto, ProductoActualizarSolicitud datos);
    Task EliminarAsync(int idProducto);
}

public class ProductoApiRepository : IProductoApiRepository
{
    private readonly IConexionSql _conexion;

    public ProductoApiRepository(IConexionSql conexion)
    {
        _conexion = conexion;
    }

    public async Task<List<ProductoRespuesta>> ListarAsync(string? texto = null, int? idCategoria = null, bool? soloActivos = null)
    {
        var lista = new List<ProductoRespuesta>();
        await using var cn = _conexion.CrearConexion();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@Texto", SqlDbType.NVarChar, 150).Value = string.IsNullOrWhiteSpace(texto) ? DBNull.Value : texto.Trim();
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = idCategoria.HasValue ? idCategoria.Value : DBNull.Value;
        cmd.Parameters.Add("@SoloActivos", SqlDbType.Bit).Value = soloActivos.HasValue ? soloActivos.Value : DBNull.Value;

        await cn.OpenAsync();
        await using var lector = await cmd.ExecuteReaderAsync();
        while (await lector.ReadAsync())
        {
            lista.Add(LeerProducto(lector));
        }

        return lista;
    }

    public async Task<ProductoRespuesta?> ObtenerPorIdAsync(int idProducto)
    {
        await using var cn = _conexion.CrearConexion();
        await using var cmd = new SqlCommand("dbo.usp_Producto_ObtenerPorId", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = idProducto;

        await cn.OpenAsync();
        await using var lector = await cmd.ExecuteReaderAsync();
        return await lector.ReadAsync() ? LeerProducto(lector) : null;
    }

    public async Task<int> InsertarAsync(ProductoCrearSolicitud datos)
    {
        await using var cn = _conexion.CrearConexion();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Insertar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@SKU", SqlDbType.VarChar, 30).Value = datos.SKU.Trim();
        cmd.Parameters.Add("@Nombre", SqlDbType.NVarChar, 150).Value = datos.Nombre.Trim();
        cmd.Parameters.Add("@Marca", SqlDbType.NVarChar, 80).Value = datos.Marca.Trim();
        cmd.Parameters.Add("@Descripcion", SqlDbType.NVarChar, 500).Value = string.IsNullOrWhiteSpace(datos.Descripcion) ? DBNull.Value : datos.Descripcion.Trim();
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = datos.IdCategoria;
        cmd.Parameters.Add(new SqlParameter("@PrecioVenta", SqlDbType.Decimal)
        {
            Precision = 10,
            Scale = 2,
            Value = datos.PrecioVenta
        });
        cmd.Parameters.Add("@ImagenUrl", SqlDbType.NVarChar, 300).Value = string.IsNullOrWhiteSpace(datos.ImagenUrl) ? DBNull.Value : datos.ImagenUrl.Trim();
        cmd.Parameters.Add("@StockInicial", SqlDbType.Int).Value = datos.StockInicial;
        cmd.Parameters.Add("@StockMinimo", SqlDbType.Int).Value = datos.StockMinimo;
        cmd.Parameters.Add("@Ubicacion", SqlDbType.NVarChar, 80).Value = string.IsNullOrWhiteSpace(datos.Ubicacion) ? DBNull.Value : datos.Ubicacion.Trim();

        var salida = new SqlParameter("@IdProductoGenerado", SqlDbType.Int)
        {
            Direction = ParameterDirection.Output
        };
        cmd.Parameters.Add(salida);

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
        return (int)salida.Value;
    }

    public async Task ActualizarAsync(int idProducto, ProductoActualizarSolicitud datos)
    {
        await using var cn = _conexion.CrearConexion();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Actualizar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = idProducto;
        cmd.Parameters.Add("@SKU", SqlDbType.VarChar, 30).Value = datos.SKU.Trim();
        cmd.Parameters.Add("@Nombre", SqlDbType.NVarChar, 150).Value = datos.Nombre.Trim();
        cmd.Parameters.Add("@Marca", SqlDbType.NVarChar, 80).Value = datos.Marca.Trim();
        cmd.Parameters.Add("@Descripcion", SqlDbType.NVarChar, 500).Value = string.IsNullOrWhiteSpace(datos.Descripcion) ? DBNull.Value : datos.Descripcion.Trim();
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = datos.IdCategoria;
        cmd.Parameters.Add(new SqlParameter("@PrecioVenta", SqlDbType.Decimal)
        {
            Precision = 10,
            Scale = 2,
            Value = datos.PrecioVenta
        });
        cmd.Parameters.Add("@ImagenUrl", SqlDbType.NVarChar, 300).Value = string.IsNullOrWhiteSpace(datos.ImagenUrl) ? DBNull.Value : datos.ImagenUrl.Trim();
        cmd.Parameters.Add("@Estado", SqlDbType.Bit).Value = datos.Estado;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    public async Task EliminarAsync(int idProducto)
    {
        await using var cn = _conexion.CrearConexion();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Eliminar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = idProducto;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    private static ProductoRespuesta LeerProducto(SqlDataReader lector)
    {
        var idxDesc = lector.GetOrdinal("Descripcion");
        var idxImg = lector.GetOrdinal("ImagenUrl");
        var idxUbic = lector.GetOrdinal("Ubicacion");

        return new ProductoRespuesta
        {
            IdProducto = lector.GetInt32(lector.GetOrdinal("IdProducto")),
            SKU = lector.GetString(lector.GetOrdinal("SKU")),
            Nombre = lector.GetString(lector.GetOrdinal("Nombre")),
            Marca = lector.GetString(lector.GetOrdinal("Marca")),
            Descripcion = lector.IsDBNull(idxDesc) ? null : lector.GetString(idxDesc),
            IdCategoria = lector.GetInt32(lector.GetOrdinal("IdCategoria")),
            NombreCategoria = lector.GetString(lector.GetOrdinal("NombreCategoria")),
            PrecioVenta = lector.GetDecimal(lector.GetOrdinal("PrecioVenta")),
            ImagenUrl = lector.IsDBNull(idxImg) ? null : lector.GetString(idxImg),
            Estado = lector.GetBoolean(lector.GetOrdinal("Estado")),
            StockActual = lector.GetInt32(lector.GetOrdinal("StockActual")),
            StockMinimo = lector.GetInt32(lector.GetOrdinal("StockMinimo")),
            Ubicacion = lector.IsDBNull(idxUbic) ? null : lector.GetString(idxUbic)
        };
    }
}
