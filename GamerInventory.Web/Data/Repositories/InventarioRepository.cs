using System.Data;
using GamerInventory.Web.Models.Entities;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Data.Repositories;

public class InventarioRepository
{
    private readonly IDbConnectionFactory _connectionFactory;

    public InventarioRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<List<InventarioItem>> ListarAsync(string? texto = null, int? idCategoria = null, bool soloStockBajo = false)
    {
        var lista = new List<InventarioItem>();
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Inventario_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@Texto", SqlDbType.NVarChar, 150).Value = string.IsNullOrWhiteSpace(texto) ? DBNull.Value : texto.Trim();
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = idCategoria.HasValue ? idCategoria.Value : DBNull.Value;
        cmd.Parameters.Add("@SoloStockBajo", SqlDbType.Bit).Value = soloStockBajo;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            var ordUbic = dr.GetOrdinal("Ubicacion");
            var precio = dr.GetDecimal(dr.GetOrdinal("PrecioVenta"));
            var stock = dr.GetInt32(dr.GetOrdinal("StockActual"));

            lista.Add(new InventarioItem
            {
                IdInventario = dr.GetInt32(dr.GetOrdinal("IdInventario")),
                IdProducto = dr.GetInt32(dr.GetOrdinal("IdProducto")),
                SKU = dr.GetString(dr.GetOrdinal("SKU")),
                NombreProducto = dr.GetString(dr.GetOrdinal("NombreProducto")),
                Marca = dr.GetString(dr.GetOrdinal("Marca")),
                IdCategoria = dr.GetInt32(dr.GetOrdinal("IdCategoria")),
                NombreCategoria = dr.GetString(dr.GetOrdinal("NombreCategoria")),
                PrecioVenta = precio,
                StockActual = stock,
                StockMinimo = dr.GetInt32(dr.GetOrdinal("StockMinimo")),
                Ubicacion = dr.IsDBNull(ordUbic) ? null : dr.GetString(ordUbic),
                FechaActualizacion = dr.GetDateTime(dr.GetOrdinal("FechaActualizacion")),
                EstadoStock = dr.GetString(dr.GetOrdinal("EstadoStock")),
                ValorizacionVenta = Math.Round(stock * precio, 2)
            });
        }
        return lista;
    }

    public async Task ActualizarMinimoUbicacionAsync(int idInventario, int stockMinimo, string? ubicacion)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Inventario_ActualizarMinimoUbicacion", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdInventario", SqlDbType.Int).Value = idInventario;
        cmd.Parameters.Add("@StockMinimo", SqlDbType.Int).Value = stockMinimo;
        cmd.Parameters.Add("@Ubicacion", SqlDbType.NVarChar, 80).Value = string.IsNullOrWhiteSpace(ubicacion) ? DBNull.Value : ubicacion.Trim();

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }
}
