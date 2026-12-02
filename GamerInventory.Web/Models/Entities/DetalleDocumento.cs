namespace GamerInventory.Web.Models.Entities;

public class DetalleDocumento
{
    public int IdDetalleDocumento { get; set; }
    public int IdDocumento { get; set; }
    public int IdProducto { get; set; }
    public string SKU { get; set; } = string.Empty;
    public string NombreProducto { get; set; } = string.Empty;
    public string Marca { get; set; } = string.Empty;
    public string NombreCategoria { get; set; } = string.Empty;
    public int Cantidad { get; set; }
    public decimal MontoUnitario { get; set; }
    public decimal SubTotal { get; set; }
}
