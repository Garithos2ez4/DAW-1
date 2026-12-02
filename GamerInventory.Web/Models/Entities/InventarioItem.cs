namespace GamerInventory.Web.Models.Entities;

public class InventarioItem
{
    public int IdInventario { get; set; }
    public int IdProducto { get; set; }
    public string SKU { get; set; } = string.Empty;
    public string NombreProducto { get; set; } = string.Empty;
    public string Marca { get; set; } = string.Empty;
    public int IdCategoria { get; set; }
    public string NombreCategoria { get; set; } = string.Empty;
    public decimal PrecioVenta { get; set; }
    public int StockActual { get; set; }
    public int StockMinimo { get; set; }
    public string? Ubicacion { get; set; }
    public DateTime FechaActualizacion { get; set; }
    public string EstadoStock { get; set; } = "NORMAL";
    public decimal ValorizacionVenta { get; set; }
}
