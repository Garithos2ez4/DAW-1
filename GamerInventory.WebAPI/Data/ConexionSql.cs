using Microsoft.Data.SqlClient;

namespace GamerInventory.WebAPI.Data;

public interface IConexionSql
{
    SqlConnection CrearConexion();
}

public class ConexionSql : IConexionSql
{
    private readonly string _cadenaConexion;

    public ConexionSql(IConfiguration configuracion)
    {
        _cadenaConexion = configuracion.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("No se encontró la cadena de conexión DefaultConnection.");
    }

    public SqlConnection CrearConexion()
    {
        return new SqlConnection(_cadenaConexion);
    }
}
