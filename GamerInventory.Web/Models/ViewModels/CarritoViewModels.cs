using System.ComponentModel.DataAnnotations;
using GamerInventory.Web.Models.Entities;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace GamerInventory.Web.Models.ViewModels;

public class CarritoItemViewModel
{
    public int IdProducto { get; set; }
    public string SKU { get; set; } = string.Empty;
    public string NombreProducto { get; set; } = string.Empty;
    public string Marca { get; set; } = string.Empty;
    public string? ImagenUrl { get; set; }
    public int StockDisponible { get; set; }
    public int Cantidad { get; set; }
    public decimal MontoUnitario { get; set; }
    public decimal SubTotal => Math.Round(Cantidad * MontoUnitario, 2);
}

public class CarritoCheckoutViewModel
{
    [BindNever]
    public List<CarritoItemViewModel> Items { get; set; } = [];
    [BindNever]
    public List<TipoDocumento> TiposDocumento { get; set; } = [];

    [Range(1, int.MaxValue, ErrorMessage = "Seleccione el tipo de documento.")]
    [Display(Name = "Tipo de Documento")]
    public int IdTipoDocumento { get; set; }

    [Required(ErrorMessage = "La serie es obligatoria.")]
    [StringLength(10)]
    public string Serie { get; set; } = "B001";

    [Required(ErrorMessage = "El número es obligatorio.")]
    [StringLength(20)]
    [Display(Name = "Número de Comprobante")]
    public string Numero { get; set; } = string.Empty;

    [Required(ErrorMessage = "La fecha es obligatoria.")]
    [DataType(DataType.Date)]
    [Display(Name = "Fecha de Emisión")]
    public DateTime FechaEmision { get; set; } = DateTime.Today;

    [Required(ErrorMessage = "Ingrese RUC o DNI.")]
    [StringLength(15)]
    [Display(Name = "DNI / RUC Cliente")]
    public string RucDni { get; set; } = string.Empty;

    [Required(ErrorMessage = "Ingrese el nombre o razón social.")]
    [StringLength(150)]
    [Display(Name = "Nombre / Razón Social")]
    public string RazonSocial { get; set; } = string.Empty;

    [StringLength(50)]
    [Display(Name = "Motivo de Egreso")]
    public string Motivo { get; set; } = "Venta";

    [Display(Name = "Comprobante Adjunto (opcional: PDF, JPG, PNG)")]
    public IFormFile? ArchivoComprobante { get; set; }

    public decimal SubTotal => Items.Sum(x => x.SubTotal);
}
