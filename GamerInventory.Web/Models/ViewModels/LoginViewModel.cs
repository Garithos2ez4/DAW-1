using System.ComponentModel.DataAnnotations;

namespace GamerInventory.Web.Models.ViewModels;

public class LoginViewModel
{
    [Required(ErrorMessage = "Ingrese su correo electrónico.")]
    [EmailAddress(ErrorMessage = "Formato de correo inválido.")]
    [Display(Name = "Correo Electrónico")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Ingrese su contraseña.")]
    [DataType(DataType.Password)]
    [Display(Name = "Contraseña")]
    public string Password { get; set; } = string.Empty;

    public bool Recordarme { get; set; }
    public string? ReturnUrl { get; set; }
}
