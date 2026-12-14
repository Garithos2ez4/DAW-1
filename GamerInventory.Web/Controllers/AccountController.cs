using System.Security.Claims;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models.ViewModels;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GamerInventory.Web.Controllers;

public class AccountController : Controller
{
    private readonly UsuarioRepository _usuarioRepo;
    private readonly IPasswordService _passwordService;

    public AccountController(UsuarioRepository usuarioRepo, IPasswordService passwordService)
    {
        _usuarioRepo = usuarioRepo;
        _passwordService = passwordService;
    }

    [AllowAnonymous]
    [HttpGet]
    public IActionResult Login(string? returnUrl = null)
    {
        if (User.Identity?.IsAuthenticated == true)
            return RedirectToAction("Index", "Home");

        return View(new LoginViewModel { ReturnUrl = returnUrl });
    }

    [AllowAnonymous]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Login(LoginViewModel model)
    {
        if (!ModelState.IsValid)
            return View(model);

        var usuario = await _usuarioRepo.AutenticarAsync(model.Email);
        if (usuario == null || !usuario.Estado)
        {
            ModelState.AddModelError(string.Empty, "Credenciales inválidas o usuario inactivo.");
            return View(model);
        }

        var (isValid, needsRehash) = _passwordService.VerifyPassword(usuario.PasswordHash, model.Password);
        if (!isValid)
        {
            ModelState.AddModelError(string.Empty, "Correo o contraseña incorrectos.");
            return View(model);
        }

        if (needsRehash)
        {
            var nuevoHash = _passwordService.HashPassword(model.Password);
            await _usuarioRepo.ActualizarAsync(usuario, nuevoHash);
        }

        HttpContext.Session.Clear();
        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, usuario.IdUsuario.ToString()),
            new(ClaimTypes.Name, usuario.NombreCompleto),
            new(ClaimTypes.Email, usuario.Email),
            new(ClaimTypes.Role, usuario.NombreRol)
        };

        var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        var principal = new ClaimsPrincipal(identity);

        await HttpContext.SignInAsync(
            CookieAuthenticationDefaults.AuthenticationScheme,
            principal,
            new AuthenticationProperties
            {
                IsPersistent = model.Recordarme,
                ExpiresUtc = DateTimeOffset.UtcNow.AddHours(8)
            });

        if (!string.IsNullOrWhiteSpace(model.ReturnUrl) && Url.IsLocalUrl(model.ReturnUrl))
            return Redirect(model.ReturnUrl);

        if (usuario.NombreRol.Equals("Cliente", StringComparison.OrdinalIgnoreCase))
            return RedirectToAction("Catalogo", "Carrito");

        return RedirectToAction("Index", "Home");
    }

    [Authorize]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Logout()
    {
        HttpContext.Session.Clear();
        await HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
        return RedirectToAction(nameof(Login));
    }

    [AllowAnonymous]
    [HttpGet]
    public IActionResult AccessDenied()
    {
        return View();
    }
}
