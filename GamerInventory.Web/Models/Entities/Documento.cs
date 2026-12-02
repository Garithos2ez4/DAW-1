namespace GamerInventory.Web.Models.Entities;

public class Documento
{
    public int IdDocumento { get; set; }
    public int IdTipoDocumento { get; set; }
    public string CodigoTipoDocumento { get; set; } = string.Empty;
    public string NombreTipoDocumento { get; set; } = string.Empty;
    public string TipoOperacion { get; set; } = string.Empty;
    public string Serie { get; set; } = string.Empty;
    public string Numero { get; set; } = string.Empty;
    public string NumeroCompleto => string.IsNullOrEmpty(Serie) ? Numero : $"{Serie}-{Numero}";
    public DateTime FechaEmision { get; set; }
    public string RucDni { get; set; } = string.Empty;
    public string RazonSocial { get; set; } = string.Empty;
    public decimal SubTotal { get; set; }
    public decimal IGV { get; set; }
    public decimal MontoTotal { get; set; }
    public string? RutaArchivo { get; set; }
    public string? NombreArchivo { get; set; }
    public int IdUsuario { get; set; }
    public string NombreUsuario { get; set; } = string.Empty;
    public DateTime FechaRegistro { get; set; }
    public bool Estado { get; set; }
    public int TotalItems { get; set; }
}
