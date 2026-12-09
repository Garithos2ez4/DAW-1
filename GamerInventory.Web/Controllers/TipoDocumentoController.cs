using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models.Entities;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Controllers;

[Authorize(Roles = "Administrador")]
public class TipoDocumentoController : Controller
{
    private readonly CatalogoRepository _catalogoRepo;

    public TipoDocumentoController(CatalogoRepository catalogoRepo)
    {
        _catalogoRepo = catalogoRepo;
    }

    public async Task<IActionResult> Index()
    {
        var tipos = await _catalogoRepo.ListarTiposDocumentoAsync();
        return View(tipos);
    }

    [HttpGet]
    public IActionResult Crear()
    {
        return View(new TipoDocumento());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Crear(TipoDocumento model)
    {
        if (!ModelState.IsValid) return View(model);

        try
        {
            await _catalogoRepo.InsertarTipoDocumentoAsync(model);
            TempData["Success"] = $"Tipo de documento '{model.Nombre}' creado.";
            return RedirectToAction(nameof(Index));
        }
        catch (SqlException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View(model);
        }
    }

    [HttpGet]
    public async Task<IActionResult> Editar(int id)
    {
        var tipo = await _catalogoRepo.ObtenerTipoDocumentoPorIdAsync(id);
        if (tipo == null) return NotFound();
        return View(tipo);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Editar(TipoDocumento model)
    {
        if (!ModelState.IsValid) return View(model);

        try
        {
            await _catalogoRepo.ActualizarTipoDocumentoAsync(model);
            TempData["Success"] = $"Tipo de documento '{model.Nombre}' actualizado.";
            return RedirectToAction(nameof(Index));
        }
        catch (SqlException ex)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            return View(model);
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CambiarEstado(int id, bool estado)
    {
        try
        {
            await _catalogoRepo.CambiarEstadoTipoDocumentoAsync(id, estado);
            return Json(new { ok = true, mensaje = estado ? "Tipo activado." : "Tipo desactivado." });
        }
        catch (SqlException ex)
        {
            return Json(new { ok = false, mensaje = ex.Message });
        }
    }
}
