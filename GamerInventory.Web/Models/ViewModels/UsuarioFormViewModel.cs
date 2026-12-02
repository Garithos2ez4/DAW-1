using System.ComponentModel.DataAnnotations;
using GamerInventory.Web.Models.Entities;

namespace GamerInventory.Web.Models.ViewModels;

public class UsuarioFormViewModel
{
    public int IdUsuario { get; set; }

    [Required(ErrorMessage = "Los nombres son obligatorios.")]
    [StringLength(80)]
    public string Nombres { get; set; } = string.Empty;

    [Required(ErrorMessage = "Los apellidos son obligatorios.")]
    [StringLength(80)]
    public string Apellidos { get; set; } = string.Empty;

    [Required(ErrorMessage = "El correo es obligatorio.")]
    [EmailAddress(ErrorMessage = "Correo inválido.")]
    [StringLength(120)]
    public string Email { get; set; } = string.Empty;

    [DataType(DataType.Password)]
    [Display(Name = "Contraseña")]
    [StringLength(100, MinimumLength = 6, ErrorMessage = "Mínimo 6 caracteres.")]
    public string? Password { get; set; }

    [Required(ErrorMessage = "Seleccione un rol.")]
    [Range(1, int.MaxValue, ErrorMessage = "Seleccione un rol válido.")]
    [Display(Name = "Perfil / Rol")]
    public int IdRol { get; set; }

    public bool Estado { get; set; } = true;

    public List<Rol> Roles { get; set; } = [];
}
