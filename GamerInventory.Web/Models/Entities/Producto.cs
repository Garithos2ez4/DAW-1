namespace GamerInventory.Web.Models.Entities;

public class Producto
{
    public int IdProducto { get; set; }
    public string SKU { get; set; } = string.Empty;
    public string Nombre { get; set; } = string.Empty;
    public string Marca { get; set; } = string.Empty;
    public string? Descripcion { get; set; }
    public int IdCategoria { get; set; }
    public string NombreCategoria { get; set; } = string.Empty;
    public decimal PrecioVenta { get; set; }
    public string? ImagenUrl { get; set; }
    public bool Estado { get; set; }
    public DateTime FechaCreacion { get; set; }

    // Proyección desde Inventario
    public int StockActual { get; set; }
    public int StockMinimo { get; set; }
    public string? Ubicacion { get; set; }
}
