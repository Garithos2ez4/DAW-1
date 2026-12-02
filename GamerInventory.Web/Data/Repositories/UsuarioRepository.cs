using System.Data;
using GamerInventory.Web.Models.Entities;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Data.Repositories;

public class UsuarioRepository
{
    private readonly IDbConnectionFactory _connectionFactory;

    public UsuarioRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<Usuario?> AutenticarAsync(string email)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Usuario_Autenticar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@Email", SqlDbType.NVarChar, 120).Value = email;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        if (!await dr.ReadAsync()) return null;

        return new Usuario
        {
            IdUsuario = dr.GetInt32(dr.GetOrdinal("IdUsuario")),
            Nombres = dr.GetString(dr.GetOrdinal("Nombres")),
            Apellidos = dr.GetString(dr.GetOrdinal("Apellidos")),
            Email = dr.GetString(dr.GetOrdinal("Email")),
            PasswordHash = dr.GetString(dr.GetOrdinal("PasswordHash")),
            IdRol = dr.GetInt32(dr.GetOrdinal("IdRol")),
            NombreRol = dr.GetString(dr.GetOrdinal("NombreRol")),
            Estado = dr.GetBoolean(dr.GetOrdinal("Estado"))
        };
    }

    public async Task<List<Usuario>> ListarAsync(string? texto = null, int? idRol = null, bool? soloActivos = null)
    {
        var lista = new List<Usuario>();
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Usuario_Listar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@Texto", SqlDbType.NVarChar, 120).Value = string.IsNullOrWhiteSpace(texto) ? DBNull.Value : texto.Trim();
        cmd.Parameters.Add("@IdRol", SqlDbType.Int).Value = idRol.HasValue ? idRol.Value : DBNull.Value;
        cmd.Parameters.Add("@SoloActivos", SqlDbType.Bit).Value = soloActivos.HasValue ? soloActivos.Value : DBNull.Value;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        while (await dr.ReadAsync())
        {
            lista.Add(MapUsuarioListado(dr));
        }
        return lista;
    }

    public async Task<Usuario?> ObtenerPorIdAsync(int idUsuario)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Usuario_ObtenerPorId", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdUsuario", SqlDbType.Int).Value = idUsuario;

        await cn.OpenAsync();
        await using var dr = await cmd.ExecuteReaderAsync();
        if (!await dr.ReadAsync()) return null;

        return MapUsuarioListado(dr);
    }

    public async Task<int> InsertarAsync(Usuario usuario)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Usuario_Insertar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@Nombres", SqlDbType.NVarChar, 80).Value = usuario.Nombres;
        cmd.Parameters.Add("@Apellidos", SqlDbType.NVarChar, 80).Value = usuario.Apellidos;
        cmd.Parameters.Add("@Email", SqlDbType.NVarChar, 120).Value = usuario.Email;
        cmd.Parameters.Add("@PasswordHash", SqlDbType.NVarChar, 256).Value = usuario.PasswordHash;
        cmd.Parameters.Add("@IdRol", SqlDbType.Int).Value = usuario.IdRol;

        var outId = new SqlParameter("@IdUsuarioGenerado", SqlDbType.Int)
        {
            Direction = ParameterDirection.Output
        };
        cmd.Parameters.Add(outId);

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
        return (int)outId.Value;
    }

    public async Task ActualizarAsync(Usuario usuario, string? nuevoPasswordHash = null)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Usuario_Actualizar", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdUsuario", SqlDbType.Int).Value = usuario.IdUsuario;
        cmd.Parameters.Add("@Nombres", SqlDbType.NVarChar, 80).Value = usuario.Nombres;
        cmd.Parameters.Add("@Apellidos", SqlDbType.NVarChar, 80).Value = usuario.Apellidos;
        cmd.Parameters.Add("@Email", SqlDbType.NVarChar, 120).Value = usuario.Email;
        cmd.Parameters.Add("@PasswordHash", SqlDbType.NVarChar, 256).Value =
            string.IsNullOrWhiteSpace(nuevoPasswordHash) ? DBNull.Value : nuevoPasswordHash;
        cmd.Parameters.Add("@IdRol", SqlDbType.Int).Value = usuario.IdRol;
        cmd.Parameters.Add("@Estado", SqlDbType.Bit).Value = usuario.Estado;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    public async Task CambiarEstadoAsync(int idUsuario, bool estado)
    {
        await using var cn = _connectionFactory.CreateConnection();
        await using var cmd = new SqlCommand("dbo.usp_Usuario_CambiarEstado", cn)
        {
            CommandType = CommandType.StoredProcedure
        };
        cmd.Parameters.Add("@IdUsuario", SqlDbType.Int).Value = idUsuario;
        cmd.Parameters.Add("@Estado", SqlDbType.Bit).Value = estado;

        await cn.OpenAsync();
        await cmd.ExecuteNonQueryAsync();
    }

    private static Usuario MapUsuarioListado(SqlDataReader dr)
    {
        return new Usuario
        {
            IdUsuario = dr.GetInt32(dr.GetOrdinal("IdUsuario")),
            Nombres = dr.GetString(dr.GetOrdinal("Nombres")),
            Apellidos = dr.GetString(dr.GetOrdinal("Apellidos")),
            Email = dr.GetString(dr.GetOrdinal("Email")),
            IdRol = dr.GetInt32(dr.GetOrdinal("IdRol")),
            NombreRol = dr.GetString(dr.GetOrdinal("NombreRol")),
            Estado = dr.GetBoolean(dr.GetOrdinal("Estado")),
            FechaCreacion = dr.GetDateTime(dr.GetOrdinal("FechaCreacion"))
        };
    }
}
