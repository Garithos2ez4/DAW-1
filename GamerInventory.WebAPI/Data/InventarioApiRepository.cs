using System.Data;
using GamerInventory.WebAPI.Models;
using Microsoft.Data.SqlClient;

namespace GamerInventory.WebAPI.Data;

public interface IInventarioApiRepository
{
    Task<List<InventarioRespuesta>> ListarAsync(string? texto = null, int? idCategoria = null, bool soloStockBajo = false);
    Task<List<CategoriaRespuesta>> ListarCategoriasAsync();
    Task ActualizarMinimoUbicacionAsync(int idInventario, int stockMinimo, string? ubicacion);
}

public class InventarioApiRepository : IInventarioApiRepository
{
    private readonly IConexionSql _conexion;

    public InventarioApiRepository(IConexionSql conexion)
    {
        _conexion = conexion;
    }

    public async Task<List<InventarioRespuesta>> ListarAsync(string? texto = null, int? idCategoria = null, bool soloStockBajo = false)
    {
        var lista = new List<InventarioRespuesta>();
        await using var cn = _conexion.CrearConexion();
        await using var cmd = new SqlCommand("dbo.usp_Inventario_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        cmd.Parameters.Add("@Texto", SqlDbType.NVarChar, 150).Value = string.IsNullOrWhiteSpace(texto) ? DBNull.Value : texto.Trim();
        cmd.Parameters.Add("@IdCategoria", SqlDbType.Int).Value = idCategoria.HasValue ? idCategoria.Value : DBNull.Value;
        cmd.Parameters.Add("@SoloStockBajo", SqlDbType.Bit).Value = soloStockBajo;

        await cn.OpenAsync();
        await using var lector = await cmd.ExecuteReaderAsync();
        while (await lector.ReadAsync())
        {
            var idxUbic = lector.GetOrdinal("Ubicacion");
            var precio = lector.GetDecimal(lector.GetOrdinal("PrecioVenta"));
            var stock = lector.GetInt32(lector.GetOrdinal("StockActual"));

            lista.Add(new InventarioRespuesta
            {
                IdInventario = lector.GetInt32(lector.GetOrdinal("IdInventario")),
                IdProducto = lector.GetInt32(lector.GetOrdinal("IdProducto")),
                SKU = lector.GetString(lector.GetOrdinal("SKU")),
                NombreProducto = lector.GetString(lector.GetOrdinal("NombreProducto")),
                Marca = lector.GetString(lector.GetOrdinal("Marca")),
                IdCategoria = lector.GetInt32(lector.GetOrdinal("IdCategoria")),
                NombreCategoria = lector.GetString(lector.GetOrdinal("NombreCategoria")),
                PrecioVenta = precio,
                StockActual = stock,
                StockMinimo = lector.GetInt32(lector.GetOrdinal("StockMinimo")),
                Ubicacion = lector.IsDBNull(idxUbic) ? null : lector.GetString(idxUbic),
                EstadoStock = lector.GetString(lector.GetOrdinal("EstadoStock")),
                ValorizacionVenta = Math.Round(stock * precio, 2)
            });
        }

        return lista;
    }

    public async Task<List<CategoriaRespuesta>> ListarCategoriasAsync()
    {
        var lista = new List<CategoriaRespuesta>();
        await using var cn = _conexion.CrearConexion();
        await using var cmd = new SqlCommand("dbo.usp_Categoria_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        await cn.OpenAsync();
        await using var lector = await cmd.ExecuteReaderAsync();
        while (await lector.ReadAsync())
        {
            var idxDesc = lector.GetOrdinal("Descripcion");
            lista.Add(new CategoriaRespuesta
            {
                IdCategoria = lector.GetInt32(lector.GetOrdinal("IdCategoria")),
                Nombre = lector.GetString(lector.GetOrdinal("Nombre")),
                Descripcion = lector.IsDBNull(idxDesc) ? null : lector.GetString(idxDesc),
                Estado = lector.GetBoolean(lector.GetOrdinal("Estado"))
            });
        }

        return lista;
    }

    public async Task ActualizarMinimoUbicacionAsync(int idInventario, int stockMinimo, string? ubicacion)
    {
        await using var cn = _conexion.CrearConexion();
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
