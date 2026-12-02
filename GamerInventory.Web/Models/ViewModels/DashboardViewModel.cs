using GamerInventory.Web.Models.Entities;

namespace GamerInventory.Web.Models.ViewModels;

public class DashboardViewModel
{
    public int TotalProductosActivos { get; set; }
    public int ProductosStockBajo { get; set; }
    public int ProductosAgotados { get; set; }
    public decimal ValorInventarioVenta { get; set; }
    public decimal IngresosMesActual { get; set; }
    public decimal EgresosMesActual { get; set; }
    public int TotalDocumentosMes { get; set; }
    public List<Documento> UltimosDocumentos { get; set; } = [];
}
