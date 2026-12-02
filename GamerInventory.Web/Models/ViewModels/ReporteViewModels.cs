using GamerInventory.Web.Models.Entities;

namespace GamerInventory.Web.Models.ViewModels;

public class DocumentoDetalleViewModel
{
    public Documento Cabecera { get; set; } = new();
    public List<DetalleDocumento> Detalles { get; set; } = [];
}

public class PaginadoViewModel<T>
{
    public List<T> Items { get; set; } = [];
    public int PageNumber { get; set; } = 1;
    public int PageSize { get; set; } = 10;
    public int TotalRegistros { get; set; }
    public int TotalPaginas => PageSize <= 0 ? 1 : Math.Max(1, (int)Math.Ceiling((double)TotalRegistros / PageSize));
    public bool TieneAnterior => PageNumber > 1;
    public bool TieneSiguiente => PageNumber < TotalPaginas;
}

public class ReporteInventarioVM
{
    public string? Texto { get; set; }
    public int? IdCategoria { get; set; }
    public string EstadoStock { get; set; } = "TODOS";
    public List<Categoria> Categorias { get; set; } = [];
    public PaginadoViewModel<InventarioItem> Resultado { get; set; } = new();
}

public class ReporteDocumentosVM
{
    public int? IdTipoDocumento { get; set; }
    public string? TipoOperacion { get; set; }
    public DateTime? FechaInicio { get; set; }
    public DateTime? FechaFin { get; set; }
    public string? SerieNumero { get; set; }
    public List<TipoDocumento> TiposDocumento { get; set; } = [];
    public PaginadoViewModel<Documento> Resultado { get; set; } = new();
}

public class ReporteKardexVM
{
    public int? IdProducto { get; set; }
    public string TipoMovimiento { get; set; } = "TODOS";
    public DateTime? FechaInicio { get; set; }
    public DateTime? FechaFin { get; set; }
    public List<Producto> Productos { get; set; } = [];
    public PaginadoViewModel<KardexMovimiento> Resultado { get; set; } = new();
}
