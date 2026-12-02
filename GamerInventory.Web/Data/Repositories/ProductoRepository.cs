using System.Data;
using GamerInventory.Web.Models.Entities;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Data.Repositories;

public class ProductoRepository
{
    private readonly IDbConnectionFactory _connectionFactory;

    public ProductoRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<List<Producto>> ListarAsync(string? texto = null, int? idCategoria = null, bool? soloActivos = null)
    {
        var lista = new List<Producto>();
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@Texto", SqlDbType.NVarChar, 150).Value = string.IsNullOrWhiteSpace(texto) ? DBNull.Value : texto.Trim();
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = idCategoria.HasValue ? idCategoria.Value : DBNull.Value;
        cmd.Parameters.Add("@SoloActivos", SqlDbType.Bit).Value = soloActivos.HasValue ? soloActivos.Value : DBNull.Value;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            lista.Add(MapProducto(dr));
        }
        return lista;
    }

    public async Task<Producto?> ObtenerPorIdAsync(int idProducto)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Producto_ObtenerPorId", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = idProducto;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        return await dr.ReadAsync() ? MapProducto(dr) : null;
    }

    public async Task<int> InsertarAsync(Producto producto, int stockInicial, int stockMinimo, string? ubicacion)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Insertar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@SKU", SqlDbType.VarChar, 30).Value = producto.SKU;
        cmd.Parameters.Add("@Nombre", SqlDbType.NVarChar, 150).Value = producto.Nombre;
        cmd.Parameters.Add("@Marca", SqlDbType.NVarChar, 80).Value = producto.Marca;
        cmd.Parameters.Add("@Descripcion", SqlDbType.NVarChar, 500).Value = string.IsNullOrWhiteSpace(producto.Descripcion) ? DBNull.Value : producto.Descripcion;
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = producto.IdCategoria;
        cmd.Parameters.Add(new SqlParameter("@PrecioVenta", SqlDbType.Decimal)
        {
            Precision = 10,
            Scale = 2,
            Value = producto.PrecioVenta
        });
        cmd.Parameters.Add("@ImagenUrl", SqlDbType.NVarChar, 300).Value = string.IsNullOrWhiteSpace(producto.ImagenUrl) ? DBNull.Value : producto.ImagenUrl;
        cmd.Parameters.Add("@StockInicial", SqlDbType.Int).Value = stockInicial;
        cmd.Parameters.Add("@StockMinimo", SqlDbType.Int).Value = stockMinimo;
        cmd.Parameters.Add("@Ubicacion", SqlDbType.NVarChar, 80).Value = string.IsNullOrWhiteSpace(ubicacion) ? DBNull.Value : ubicacion;

        var outId = new SqlParameter("@IdProductoGenerado", SqlDbType.Int)
        {
            Direction = ParameterDirection.Output
        };
        cmd.Parameters.Add(outId);

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
        return (int)outId.Value;
    }

    public async Task ActualizarAsync(Producto producto)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Actualizar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = producto.IdProducto;
        cmd.Parameters.Add("@SKU", SqlDbType.VarChar, 30).Value = producto.SKU;
        cmd.Parameters.Add("@Nombre", SqlDbType.NVarChar, 150).Value = producto.Nombre;
        cmd.Parameters.Add("@Marca", SqlDbType.NVarChar, 80).Value = producto.Marca;
        cmd.Parameters.Add("@Descripcion", SqlDbType.NVarChar, 500).Value = string.IsNullOrWhiteSpace(producto.Descripcion) ? DBNull.Value : producto.Descripcion;
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = producto.IdCategoria;
        cmd.Parameters.Add(new SqlParameter("@PrecioVenta", SqlDbType.Decimal)
        {
            Precision = 10,
            Scale = 2,
            Value = producto.PrecioVenta
        });
        cmd.Parameters.Add("@ImagenUrl", SqlDbType.NVarChar, 300).Value = string.IsNullOrWhiteSpace(producto.ImagenUrl) ? DBNull.Value : producto.ImagenUrl;
        cmd.Parameters.Add("@Estado", SqlDbType.Bit).Value = producto.Estado;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    public async Task CambiarEstadoAsync(int idProducto, bool estado)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Producto_CambiarEstado", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = idProducto;
        cmd.Parameters.Add("@Estado", SqlDbType.Bit).Value = estado;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    public async Task EliminarAsync(int idProducto)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Producto_Eliminar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdProducto", SqlDbType.Int).Value = idProducto;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    private static Producto MapProducto(SqlDataReader dr)
    {
        var ordDesc = dr.GetOrdinal("Descripcion");
        var ordImg = dr.GetOrdinal("ImagenUrl");
        var ordUbic = dr.GetOrdinal("Ubicacion");

        return new Producto
        {
            IdProducto = dr.GetInt32(dr.GetOrdinal("IdProducto")),
            SKU = dr.GetString(dr.GetOrdinal("SKU")),
            Nombre = dr.GetString(dr.GetOrdinal("Nombre")),
            Marca = dr.GetString(dr.GetOrdinal("Marca")),
            Descripcion = dr.IsDBNull(ordDesc) ? null : dr.GetString(ordDesc),
            IdCategoria = dr.GetInt32(dr.GetOrdinal("IdCategoria")),
            NombreCategoria = dr.GetString(dr.GetOrdinal("NombreCategoria")),
            PrecioVenta = dr.GetDecimal(dr.GetOrdinal("PrecioVenta")),
            ImagenUrl = dr.IsDBNull(ordImg) ? null : dr.GetString(ordImg),
            Estado = dr.GetBoolean(dr.GetOrdinal("Estado")),
            FechaCreacion = dr.GetDateTime(dr.GetOrdinal("FechaCreacion")),
            StockActual = dr.GetInt32(dr.GetOrdinal("StockActual")),
            StockMinimo = dr.GetInt32(dr.GetOrdinal("StockMinimo")),
            Ubicacion = dr.IsDBNull(ordUbic) ? null : dr.GetString(ordUbic)
        };
    }
}
