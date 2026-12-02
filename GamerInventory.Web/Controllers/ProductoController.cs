using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models.Entities;
using GamerInventory.Web.Models.ViewModels;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Controllers;

[Authorize(Roles = "Administrador,Almacenero")]
public class ProductoController : Controller
{
    private readonly ProductoRepository _productoRepo;
    private readonly CatalogoRepository _catalogoRepo;
    private readonly IArchivoService _archivoService;

    public ProductoController(
        ProductoRepository productoRepo,
        CatalogoRepository catalogoRepo,
        IArchivoService archivoService)
    {
        _productoRepo = productoRepo;
        _catalogoRepo = catalogoRepo;
        _archivoService = archivoService;
    }

    public async Task<IActionResult> Index(string? texto, int? idCategoria, bool? soloActivos)
    {
        ViewBag.Texto = texto;
        ViewBag.IdCategoria = idCategoria;
        ViewBag.SoloActivos = soloActivos;
        ViewBag.Categorias = await _catalogoRepo.ListarCategoriasAsync();

        var productos = await _productoRepo.ListarAsync(texto, idCategoria, soloActivos);
        return View(productos);
    }

    [HttpGet]
    public async Task<IActionResult> Detalle(int id)
    {
        var producto = await _productoRepo.ObtenerPorIdAsync(id);
        if (producto == null) return NotFound();
        return View(producto);
    }

    [HttpGet]
    public async Task<IActionResult> Crear()
    {
        var vm = new ProductoFormViewModel
        {
            Categorias = await _catalogoRepo.ListarCategoriasAsync()
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Crear(ProductoFormViewModel model)
    {
        if (!ModelState.IsValid)
        {
            model.Categorias = await _catalogoRepo.ListarCategoriasAsync();
            return View(model);
        }

        try
        {
            var imagenUrl = model.ImagenUrl;
            if (model.ArchivoImagen is { Length: > 0 })
            {
                imagenUrl = await _archivoService.GuardarImagenProductoAsync(model.ArchivoImagen);
            }

            var producto = new Producto
            {
                SKU = model.SKU,
                Nombre = model.Nombre,
                Marca = model.Marca,
                Descripcion = model.Descripcion,
                IdCategoria = model.IdCategoria,
                PrecioVenta = model.PrecioVenta,
                ImagenUrl = imagenUrl
            };

            await _productoRepo.InsertarAsync(producto, model.StockInicial, model.StockMinimo, model.Ubicacion);
            TempData["Success"] = $"Producto '{model.Nombre}' registrado con inventario inicial.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Categorias = await _catalogoRepo.ListarCategoriasAsync();
            return View(model);
        }
    }

    [HttpGet]
    public async Task<IActionResult> Editar(int id)
    {
        var producto = await _productoRepo.ObtenerPorIdAsync(id);
        if (producto == null) return NotFound();

        var vm = new ProductoFormViewModel
        {
            IdProducto = producto.IdProducto,
            SKU = producto.SKU,
            Nombre = producto.Nombre,
            Marca = producto.Marca,
            Descripcion = producto.Descripcion,
            IdCategoria = producto.IdCategoria,
            PrecioVenta = producto.PrecioVenta,
            ImagenUrl = producto.ImagenUrl,
            StockInicial = producto.StockActual,
            StockMinimo = producto.StockMinimo,
            Ubicacion = producto.Ubicacion,
            Estado = producto.Estado,
            Categorias = await _catalogoRepo.ListarCategoriasAsync()
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Editar(ProductoFormViewModel model)
    {
        if (!ModelState.IsValid)
        {
            model.Categorias = await _catalogoRepo.ListarCategoriasAsync();
            return View(model);
        }

        try
        {
            var imagenUrl = model.ImagenUrl;
            if (model.ArchivoImagen is { Length: > 0 })
            {
                imagenUrl = await _archivoService.GuardarImagenProductoAsync(model.ArchivoImagen);
            }

            var producto = new Producto
            {
                IdProducto = model.IdProducto,
                SKU = model.SKU,
                Nombre = model.Nombre,
                Marca = model.Marca,
                Descripcion = model.Descripcion,
                IdCategoria = model.IdCategoria,
                PrecioVenta = model.PrecioVenta,
                ImagenUrl = imagenUrl,
                Estado = model.Estado
            };

            await _productoRepo.ActualizarAsync(producto);
            TempData["Success"] = $"Producto '{model.Nombre}' actualizado correctamente.";
            return RedirectToAction(nameof(Index));
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Categorias = await _catalogoRepo.ListarCategoriasAsync();
            return View(model);
        }
    }

    [HttpPost]
    public async Task<IActionResult> CambiarEstado(int id, bool estado)
    {
        try
        {
            await _productoRepo.CambiarEstadoAsync(id, estado);
            return Json(new { ok = true, mensaje = estado ? "Producto activado." : "Producto desactivado." });
        }
        catch (SqlException ex)
        {
            return Json(new { ok = false, mensaje = ex.Message });
        }
    }

    [HttpPost]
    public async Task<IActionResult> Eliminar(int id)
    {
        try
        {
            await _productoRepo.EliminarAsync(id);
            return Json(new { ok = true, mensaje = "Producto eliminado permanentemente." });
        }
        catch (SqlException ex)
        {
            return Json(new { ok = false, mensaje = ex.Message });
        }
    }

    [HttpGet]
    public async Task<IActionResult> BuscarJson(string? texto)
    {
        var items = await _productoRepo.ListarAsync(texto, null, true);
        var data = items.Select(p => new
        {
            p.IdProducto,
            p.SKU,
            p.Nombre,
            p.Marca,
            p.PrecioVenta,
            p.StockActual
        });
        return Json(data);
    }
}
