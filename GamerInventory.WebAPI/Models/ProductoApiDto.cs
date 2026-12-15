using System.ComponentModel.DataAnnotations;

namespace GamerInventory.WebAPI.Models;

public class ProductoRespuesta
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
    public int StockActual { get; set; }
    public int StockMinimo { get; set; }
    public string? Ubicacion { get; set; }
}

public class ProductoCrearSolicitud
{
    [Required(ErrorMessage = "El SKU es obligatorio.")]
    [StringLength(30)]
    public string SKU { get; set; } = string.Empty;

    [Required(ErrorMessage = "El nombre es obligatorio.")]
    [StringLength(150)]
    public string Nombre { get; set; } = string.Empty;

    [Required(ErrorMessage = "La marca es obligatoria.")]
    [StringLength(80)]
    public string Marca { get; set; } = string.Empty;

    [StringLength(500)]
    public string? Descripcion { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Seleccione una categoría válida.")]
    public int IdCategoria { get; set; }

    [Range(0.01, 999999.99, ErrorMessage = "El precio debe ser mayor a cero.")]
    public decimal PrecioVenta { get; set; }

    [StringLength(300)]
    public string? ImagenUrl { get; set; }

    [Range(0, 100000)]
    public int StockInicial { get; set; }

    [Range(0, 100000)]
    public int StockMinimo { get; set; } = 5;

    [StringLength(80)]
    public string? Ubicacion { get; set; }
}

public class ProductoActualizarSolicitud
{
    [Required(ErrorMessage = "El SKU es obligatorio.")]
    [StringLength(30)]
    public string SKU { get; set; } = string.Empty;

    [Required(ErrorMessage = "El nombre es obligatorio.")]
    [StringLength(150)]
    public string Nombre { get; set; } = string.Empty;

    [Required(ErrorMessage = "La marca es obligatoria.")]
    [StringLength(80)]
    public string Marca { get; set; } = string.Empty;

    [StringLength(500)]
    public string? Descripcion { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Seleccione una categoría válida.")]
    public int IdCategoria { get; set; }

    [Range(0.01, 999999.99, ErrorMessage = "El precio debe ser mayor a cero.")]
    public decimal PrecioVenta { get; set; }

    [StringLength(300)]
    public string? ImagenUrl { get; set; }

    public bool Estado { get; set; } = true;
}

public class InventarioRespuesta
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
    public string EstadoStock { get; set; } = string.Empty;
    public decimal ValorizacionVenta { get; set; }
}

public class InventarioAjusteSolicitud
{
    [Range(0, 100000, ErrorMessage = "El stock mínimo debe ser mayor o igual a cero.")]
    public int StockMinimo { get; set; }

    [StringLength(80)]
    public string? Ubicacion { get; set; }
}

public class CategoriaRespuesta
{
    public int IdCategoria { get; set; }
    public string Nombre { get; set; } = string.Empty;
    public string? Descripcion { get; set; }
    public bool Estado { get; set; }
}
