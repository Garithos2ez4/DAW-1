using System.ComponentModel.DataAnnotations;

namespace GamerInventory.Web.Models.Entities;

public class TipoDocumento
{
    public int IdTipoDocumento { get; set; }

    [Required(ErrorMessage = "El código es obligatorio.")]
    [StringLength(10, ErrorMessage = "Máximo 10 caracteres.")]
    public string Codigo { get; set; } = string.Empty;

    [Required(ErrorMessage = "El nombre es obligatorio.")]
    [StringLength(60, ErrorMessage = "Máximo 60 caracteres.")]
    public string Nombre { get; set; } = string.Empty;

    [Display(Name = "Aplica IGV (18%)")]
    public bool AplicaIGV { get; set; } = true;

    public bool Estado { get; set; } = true;
}
