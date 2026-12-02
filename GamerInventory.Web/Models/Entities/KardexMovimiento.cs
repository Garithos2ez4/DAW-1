namespace GamerInventory.Web.Models.Entities;

public class KardexMovimiento
{
    public int IdMovimiento { get; set; }
    public string TipoMovimiento { get; set; } = string.Empty;
    public DateTime FechaMovimiento { get; set; }
    public int IdProducto { get; set; }
    public string SKU { get; set; } = string.Empty;
    public string NombreProducto { get; set; } = string.Empty;
    public int Cantidad { get; set; }
    public decimal MontoUnitario { get; set; }
    public decimal SubTotal { get; set; }
    public int? IdDocumento { get; set; }
    public string Comprobante { get; set; } = string.Empty;
    public string DetalleMotivo { get; set; } = string.Empty;
    public string NombreUsuario { get; set; } = string.Empty;
}
