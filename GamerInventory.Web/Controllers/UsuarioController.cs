using System.Security.Claims;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models.Entities;
using GamerInventory.Web.Models.ViewModels;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Controllers;

[Authorize(Roles = "Administrador")]
public class UsuarioController : Controller
{
    private readonly UsuarioRepository _usuarioRepo;
    private readonly CatalogoRepository _catalogoRepo;
    private readonly IPasswordService _passwordService;

    public UsuarioController(
        UsuarioRepository usuarioRepo,
        CatalogoRepository catalogoRepo,
        IPasswordService passwordService)
    {
        _usuarioRepo = usuarioRepo;
        _catalogoRepo = catalogoRepo;
        _passwordService = passwordService;
    }

    public async Task<IActionResult> Index(string? texto, int? idRol)
    {
        ViewBag.Texto = texto;
        ViewBag.IdRol = idRol;
        ViewBag.Roles = await _catalogoRepo.ListarRolesAsync();

        var usuarios = await _usuarioRepo.ListarAsync(texto, idRol);
        return View(usuarios);
    }

    [HttpGet]
    public async Task<IActionResult> Crear()
    {
        var vm = new UsuarioFormViewModel
        {
            Roles = await _catalogoRepo.ListarRolesAsync()
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Crear(UsuarioFormViewModel model)
    {
        if (string.IsNullOrWhiteSpace(model.Password))
            ModelState.AddModelError(nameof(model.Password), "La contraseña es obligatoria para nuevos usuarios.");

        if (!ModelState.IsValid)
        {
            model.Roles = await _catalogoRepo.ListarRolesAsync();
            return View(model);
        }

        try
        {
            var usuario = new Usuario
            {
                Nombres = model.Nombres,
                Apellidos = model.Apellidos,
                Email = model.Email,
                PasswordHash = _passwordService.HashPassword(model.Password!),
                IdRol = model.IdRol
            };

            await _usuarioRepo.InsertarAsync(usuario);
            TempData["Success"] = $"Usuario '{usuario.NombreCompleto}' creado correctamente.";
            return RedirectToAction(nameof(Index));
        }
        catch (SqlException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Roles = await _catalogoRepo.ListarRolesAsync();
            return View(model);
        }
    }

    [HttpGet]
    public async Task<IActionResult> Editar(int id)
    {
        var usuario = await _usuarioRepo.ObtenerPorIdAsync(id);
        if (usuario == null) return NotFound();

        var vm = new UsuarioFormViewModel
        {
            IdUsuario = usuario.IdUsuario,
            Nombres = usuario.Nombres,
            Apellidos = usuario.Apellidos,
            Email = usuario.Email,
            IdRol = usuario.IdRol,
            Estado = usuario.Estado,
            Roles = await _catalogoRepo.ListarRolesAsync()
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Editar(UsuarioFormViewModel model)
    {
        var actual = await _usuarioRepo.ObtenerPorIdAsync(model.IdUsuario);
        if (actual == null) return NotFound();
        if (int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var uid) && uid == model.IdUsuario)
        {
            if (!model.Estado)
                ModelState.AddModelError(nameof(model.Estado), "No puedes desactivar tu propia cuenta.");
            if (model.IdRol != actual.IdRol)
                ModelState.AddModelError(nameof(model.IdRol), "No puedes cambiar tu propio rol de administrador.");
        }
        if (!ModelState.IsValid)
        {
            model.Roles = await _catalogoRepo.ListarRolesAsync();
            return View(model);
        }

        try
        {
            var usuario = new Usuario
            {
                IdUsuario = model.IdUsuario,
                Nombres = model.Nombres,
                Apellidos = model.Apellidos,
                Email = model.Email,
                IdRol = model.IdRol,
                Estado = model.Estado
            };

            string? nuevoHash = string.IsNullOrWhiteSpace(model.Password)
                ? null
                : _passwordService.HashPassword(model.Password);

            await _usuarioRepo.ActualizarAsync(usuario, nuevoHash);
            TempData["Success"] = $"Usuario '{usuario.NombreCompleto}' actualizado.";
            return RedirectToAction(nameof(Index));
        }
        catch (SqlException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Roles = await _catalogoRepo.ListarRolesAsync();
            return View(model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CambiarEstado(int id, bool estado)
    {
        var currentUserId = int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var uid) ? uid : 0;
        if (id == currentUserId && !estado)
            return Json(new { ok = false, mensaje = "No puedes desactivar tu propia cuenta en sesión." });

        try
        {
            await _usuarioRepo.CambiarEstadoAsync(id, estado);
            return Json(new { ok = true, mensaje = estado ? "Usuario activado." : "Usuario desactivado." });
        }
        catch (SqlException ex)
        {
            return Json(new { ok = false, mensaje = ex.Message });
        }
    }
}
