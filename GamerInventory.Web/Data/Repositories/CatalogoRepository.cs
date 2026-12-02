using System.Data;
using GamerInventory.Web.Models.Entities;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Data.Repositories;

public class CatalogoRepository
{
    private readonly IDbConnectionFactory _connectionFactory;

    public CatalogoRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<List<Rol>> ListarRolesAsync()
    {
        var lista = new List<Rol>();
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Rol_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            lista.Add(new Rol
            {
                IdRol = dr.GetInt32(dr.GetOrdinal("IdRol")),
                Nombre = dr.GetString(dr.GetOrdinal("Nombre")),
                Estado = dr.GetBoolean(dr.GetOrdinal("Estado"))
            });
        }
        return lista;
    }

    public async Task<List<Categoria>> ListarCategoriasAsync()
    {
        var lista = new List<Categoria>();
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Categoria_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            var ordDesc = dr.GetOrdinal("Descripcion");
            lista.Add(new Categoria
            {
                IdCategoria = dr.GetInt32(dr.GetOrdinal("IdCategoria")),
                Nombre = dr.GetString(dr.GetOrdinal("Nombre")),
                Descripcion = dr.IsDBNull(ordDesc) ? null : dr.GetString(ordDesc),
                Estado = dr.GetBoolean(dr.GetOrdinal("Estado"))
            });
        }
        return lista;
    }

    public async Task<List<TipoDocumento>> ListarTiposDocumentoAsync(bool? soloActivos = null)
    {
        var lista = new List<TipoDocumento>();
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_TipoDocumento_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@SoloActivos", SqlDbType.Bit).Value = soloActivos.HasValue ? soloActivos.Value : DBNull.Value;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            lista.Add(MapTipoDocumento(dr));
        }
        return lista;
    }

    public async Task<TipoDocumento?> ObtenerTipoDocumentoPorIdAsync(int idTipoDocumento)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_TipoDocumento_ObtenerPorId", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdTipoDocumento", SqlDbType.Int).Value = idTipoDocumento;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        return await dr.ReadAsync() ? MapTipoDocumento(dr) : null;
    }

    public async Task<int> InsertarTipoDocumentoAsync(TipoDocumento entidad)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_TipoDocumento_Insertar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@Codigo", SqlDbType.VarChar, 10).Value = entidad.Codigo;
        cmd.Parameters.Add("@Nombre", SqlDbType.NVarChar, 60).Value = entidad.Nombre;
        cmd.Parameters.Add("@AplicaIGV", SqlDbType.Bit).Value = entidad.AplicaIGV;

        var outId = new SqlParameter("@IdTipoDocumentoGenerado", SqlDbType.Int)
        {
            Direction = ParameterDirection.Output
        };
        cmd.Parameters.Add(outId);

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
        return (int)outId.Value;
    }

    public async Task ActualizarTipoDocumentoAsync(TipoDocumento entidad)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_TipoDocumento_Actualizar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdTipoDocumento", SqlDbType.Int).Value = entidad.IdTipoDocumento;
        cmd.Parameters.Add("@Codigo", SqlDbType.VarChar, 10).Value = entidad.Codigo;
        cmd.Parameters.Add("@Nombre", SqlDbType.NVarChar, 60).Value = entidad.Nombre;
        cmd.Parameters.Add("@AplicaIGV", SqlDbType.Bit).Value = entidad.AplicaIGV;
        cmd.Parameters.Add("@Estado", SqlDbType.Bit).Value = entidad.Estado;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    public async Task CambiarEstadoTipoDocumentoAsync(int idTipoDocumento, bool estado)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_TipoDocumento_CambiarEstado", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdTipoDocumento", SqlDbType.Int).Value = idTipoDocumento;
        cmd.Parameters.Add("@Estado", SqlDbType.Bit).Value = estado;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    private static TipoDocumento MapTipoDocumento(SqlDataReader dr)
    {
        return new TipoDocumento
        {
            IdTipoDocumento = dr.GetInt32(dr.GetOrdinal("IdTipoDocumento")),
            Codigo = dr.GetString(dr.GetOrdinal("Codigo")),
            Nombre = dr.GetString(dr.GetOrdinal("Nombre")),
            AplicaIGV = dr.GetBoolean(dr.GetOrdinal("AplicaIGV")),
            Estado = dr.GetBoolean(dr.GetOrdinal("Estado"))
        };
    }
}
