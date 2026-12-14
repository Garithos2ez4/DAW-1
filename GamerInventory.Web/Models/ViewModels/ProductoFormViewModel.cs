using System.ComponentModel.DataAnnotations;
using GamerInventory.Web.Models.Entities;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace GamerInventory.Web.Models.ViewModels;

public class ProductoFormViewModel
{
    public int IdProducto { get; set; }

    [Required(ErrorMessage = "El SKU es obligatorio.")]
    [StringLength(30, ErrorMessage = "Máximo 30 caracteres.")]
    [Display(Name = "Código SKU")]
    public string SKU { get; set; } = string.Empty;

    [Required(ErrorMessage = "El nombre del producto es obligatorio.")]
    [StringLength(150, ErrorMessage = "Máximo 150 caracteres.")]
    [Display(Name = "Nombre del Producto")]
    public string Nombre { get; set; } = string.Empty;

    [Required(ErrorMessage = "La marca es obligatoria.")]
    [StringLength(80, ErrorMessage = "Máximo 80 caracteres.")]
    public string Marca { get; set; } = string.Empty;

    [StringLength(500)]
    [Display(Name = "Descripción")]
    public string? Descripcion { get; set; }

    [Required(ErrorMessage = "Seleccione una categoría.")]
    [Range(1, int.MaxValue, ErrorMessage = "Seleccione una categoría válida.")]
    [Display(Name = "Categoría")]
    public int IdCategoria { get; set; }

    [Required(ErrorMessage = "El precio de venta es obligatorio.")]
    [Range(0, 999999.99, ErrorMessage = "Ingrese un precio válido.")]
    [Display(Name = "Precio de Venta (S/)")]
    public decimal PrecioVenta { get; set; }

    [StringLength(300)]
    [Display(Name = "URL de Imagen (opcional)")]
    public string? ImagenUrl { get; set; }

    [Display(Name = "Subir Imagen del Producto (JPG, PNG, WEBP)")]
    public IFormFile? ArchivoImagen { get; set; }

    [Range(0, 100000, ErrorMessage = "Stock inicial inválido.")]
    [Display(Name = "Stock Inicial")]
    public int StockInicial { get; set; }

    [Range(0, 100000, ErrorMessage = "Stock mínimo inválido.")]
    [Display(Name = "Stock Mínimo")]
    public int StockMinimo { get; set; } = 5;

    [StringLength(80)]
    [Display(Name = "Ubicación en Almacén")]
    public string? Ubicacion { get; set; }

    public bool Estado { get; set; } = true;

    [BindNever]
    public List<Categoria> Categorias { get; set; } = [];
}
