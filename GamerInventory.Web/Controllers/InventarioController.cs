using GamerInventory.Web.Data.Repositories;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Controllers;

[Authorize(Roles = "Administrador,Almacenero")]
public class InventarioController : Controller
{
    private readonly InventarioRepository _inventarioRepo;
    private readonly CatalogoRepository _catalogoRepo;

    public InventarioController(InventarioRepository inventarioRepo, CatalogoRepository catalogoRepo)
    {
        _inventarioRepo = inventarioRepo;
        _catalogoRepo = catalogoRepo;
    }

    public async Task<IActionResult> Index(string? texto, int? idCategoria, bool soloStockBajo = false)
    {
        ViewBag.Texto = texto;
        ViewBag.IdCategoria = idCategoria;
        ViewBag.SoloStockBajo = soloStockBajo;
        ViewBag.Categorias = await _catalogoRepo.ListarCategoriasAsync();

        var items = await _inventarioRepo.ListarAsync(texto, idCategoria, soloStockBajo);
        return View(items);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ActualizarMinimoUbicacion(int idInventario, int stockMinimo, string? ubicacion)
    {
        if (!ModelState.IsValid || idInventario <= 0 || stockMinimo < 0 || stockMinimo > 100000 || ubicacion?.Length > 80)
            return Json(new { ok = false, mensaje = "Verifique el stock mínimo (0 a 100000) y la ubicación (máximo 80 caracteres)." });

        try
        {
            await _inventarioRepo.ActualizarMinimoUbicacionAsync(idInventario, stockMinimo, ubicacion);
            return Json(new { ok = true, mensaje = "Parámetros de inventario actualizados." });
        }
        catch (SqlException ex)
        {
            return Json(new { ok = false, mensaje = ex.Message });
        }
    }
}
