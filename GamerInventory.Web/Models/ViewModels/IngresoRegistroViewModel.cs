using System.ComponentModel.DataAnnotations;
using GamerInventory.Web.Models.Entities;
using Microsoft.AspNetCore.Http;

namespace GamerInventory.Web.Models.ViewModels;

public class DetalleLineaInput
{
    public int IdProducto { get; set; }
    public int Cantidad { get; set; }
    public decimal MontoUnitario { get; set; }
}

public class IngresoRegistroViewModel
{
    [Required(ErrorMessage = "Seleccione el tipo de documento.")]
    [Display(Name = "Tipo de Documento")]
    public int IdTipoDocumento { get; set; }

    [Required(ErrorMessage = "La serie es obligatoria.")]
    [StringLength(10)]
    public string Serie { get; set; } = "F001";

    [Required(ErrorMessage = "El número es obligatorio.")]
    [StringLength(20)]
    [Display(Name = "Número")]
    public string Numero { get; set; } = string.Empty;

    [Required(ErrorMessage = "La fecha de emisión es obligatoria.")]
    [DataType(DataType.Date)]
    [Display(Name = "Fecha de Emisión")]
    public DateTime FechaEmision { get; set; } = DateTime.Today;

    [Required(ErrorMessage = "El RUC o DNI es obligatorio.")]
    [StringLength(15)]
    [Display(Name = "RUC / DNI Proveedor")]
    public string RucDni { get; set; } = string.Empty;

    [Required(ErrorMessage = "La razón social es obligatoria.")]
    [StringLength(150)]
    [Display(Name = "Razón Social Proveedor")]
    public string RazonSocial { get; set; } = string.Empty;

    [StringLength(250)]
    [Display(Name = "Observación")]
    public string? Observacion { get; set; }

    [Display(Name = "Archivo de Factura / Boleta (PDF, JPG, PNG máx. 5MB)")]
    public IFormFile? ArchivoComprobante { get; set; }

    [Required(ErrorMessage = "Debe agregar al menos un producto al detalle.")]
    public string DetallesJson { get; set; } = "[]";

    public List<TipoDocumento> TiposDocumento { get; set; } = [];
    public List<Producto> ProductosDisponibles { get; set; } = [];
}
