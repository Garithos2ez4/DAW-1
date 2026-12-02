using System.Security.Claims;
using System.Text.Json;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models.ViewModels;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Controllers;

[Authorize(Roles = "Administrador,Vendedor,Cliente")]
public class CarritoController : Controller
{
    private const string SessionKey = "CARRITO_GAMER";

    private readonly ProductoRepository _productoRepo;
    private readonly CatalogoRepository _catalogoRepo;
    private readonly DocumentoTransaccionRepository _transaccionRepo;
    private readonly IArchivoService _archivoService;

    public CarritoController(
        ProductoRepository productoRepo,
        CatalogoRepository catalogoRepo,
        DocumentoTransaccionRepository transaccionRepo,
        IArchivoService archivoService)
    {
        _productoRepo = productoRepo;
        _catalogoRepo = catalogoRepo;
        _transaccionRepo = transaccionRepo;
        _archivoService = archivoService;
    }

    [HttpGet]
    public async Task<IActionResult> Catalogo(string? texto, int? idCategoria)
    {
        ViewBag.Texto = texto;
        ViewBag.IdCategoria = idCategoria;
        ViewBag.Categorias = await _catalogoRepo.ListarCategoriasAsync();

        var productos = await _productoRepo.ListarAsync(texto, idCategoria, true);
        return View(productos);
    }

    [HttpGet]
    public async Task<IActionResult> Index()
    {
        var carrito = ObtenerCarrito();
        var vm = new CarritoCheckoutViewModel
        {
            Items = carrito,
            TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true),
            FechaEmision = DateTime.Today,
            Serie = "B001",
            Numero = DateTime.Now.ToString("MMddHHmm"),
            RazonSocial = User.Identity?.Name ?? string.Empty
        };
        return View(vm);
    }

    [HttpPost]
    public async Task<IActionResult> AgregarItem(int idProducto, int cantidad = 1)
    {
        if (cantidad <= 0)
            return Json(new { ok = false, mensaje = "La cantidad debe ser mayor a cero." });

        var producto = await _productoRepo.ObtenerPorIdAsync(idProducto);
        if (producto == null || !producto.Estado)
            return Json(new { ok = false, mensaje = "El producto no está disponible." });

        if (producto.StockActual <= 0)
            return Json(new { ok = false, mensaje = $"'{producto.Nombre}' se encuentra agotado." });

        var carrito = ObtenerCarrito();
        var existente = carrito.FirstOrDefault(x => x.IdProducto == idProducto);
        var nuevaCantidad = (existente?.Cantidad ?? 0) + cantidad;

        if (nuevaCantidad > producto.StockActual)
        {
            return Json(new
            {
                ok = false,
                mensaje = $"Stock insuficiente para '{producto.Nombre}'. Disponible: {producto.StockActual}."
            });
        }

        if (existente == null)
        {
            carrito.Add(new CarritoItemViewModel
            {
                IdProducto = producto.IdProducto,
                SKU = producto.SKU,
                NombreProducto = producto.Nombre,
                Marca = producto.Marca,
                ImagenUrl = producto.ImagenUrl,
                StockDisponible = producto.StockActual,
                Cantidad = cantidad,
                MontoUnitario = producto.PrecioVenta
            });
        }
        else
        {
            existente.Cantidad = nuevaCantidad;
            existente.StockDisponible = producto.StockActual;
            existente.MontoUnitario = producto.PrecioVenta;
        }

        GuardarCarrito(carrito);

        return Json(new
        {
            ok = true,
            mensaje = $"Se agregó '{producto.Nombre}' al carrito.",
            totalItems = carrito.Sum(x => x.Cantidad),
            subTotal = carrito.Sum(x => x.SubTotal)
        });
    }

    [HttpPost]
    public async Task<IActionResult> ActualizarCantidad(int idProducto, int cantidad)
    {
        var carrito = ObtenerCarrito();
        var item = carrito.FirstOrDefault(x => x.IdProducto == idProducto);
        if (item == null)
            return Json(new { ok = false, mensaje = "El producto no está en el carrito." });

        if (cantidad <= 0)
        {
            carrito.Remove(item);
            GuardarCarrito(carrito);
            return Json(new
            {
                ok = true,
                eliminado = true,
                totalItems = carrito.Sum(x => x.Cantidad),
                itemSubTotal = 0m,
                subTotal = carrito.Sum(x => x.SubTotal)
            });
        }

        var producto = await _productoRepo.ObtenerPorIdAsync(idProducto);
        if (producto == null || cantidad > producto.StockActual)
        {
            var disp = producto?.StockActual ?? 0;
            return Json(new { ok = false, mensaje = $"Stock máximo disponible: {disp}." });
        }

        item.Cantidad = cantidad;
        item.StockDisponible = producto.StockActual;
        GuardarCarrito(carrito);

        return Json(new
        {
            ok = true,
            eliminado = false,
            totalItems = carrito.Sum(x => x.Cantidad),
            itemSubTotal = item.SubTotal,
            subTotal = carrito.Sum(x => x.SubTotal)
        });
    }

    [HttpPost]
    public IActionResult EliminarItem(int idProducto)
    {
        var carrito = ObtenerCarrito();
        carrito.RemoveAll(x => x.IdProducto == idProducto);
        GuardarCarrito(carrito);

        return Json(new
        {
            ok = true,
            totalItems = carrito.Sum(x => x.Cantidad),
            subTotal = carrito.Sum(x => x.SubTotal)
        });
    }

    [HttpPost]
    public IActionResult Vaciar()
    {
        HttpContext.Session.Remove(SessionKey);
        return Json(new { ok = true, totalItems = 0, subTotal = 0m });
    }

    [HttpGet]
    public IActionResult ObtenerConteo()
    {
        var carrito = ObtenerCarrito();
        return Json(new { totalItems = carrito.Sum(x => x.Cantidad) });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ConfirmarCompra(CarritoCheckoutViewModel model)
    {
        var carrito = ObtenerCarrito();
        if (carrito.Count == 0)
        {
            TempData["Error"] = "Tu carrito está vacío. Agrega productos antes de confirmar.";
            return RedirectToAction(nameof(Catalogo));
        }

        if (!ModelState.IsValid)
        {
            model.Items = carrito;
            model.TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true);
            return View(nameof(Index), model);
        }

        try
        {
            string? rutaArchivo = null;
            string? nombreArchivo = null;
            if (model.ArchivoComprobante is { Length: > 0 })
            {
                (rutaArchivo, nombreArchivo) = await _archivoService.GuardarComprobanteAsync(model.ArchivoComprobante);
            }

            var detalles = carrito.Select(x => new DetalleLineaInput
            {
                IdProducto = x.IdProducto,
                Cantidad = x.Cantidad,
                MontoUnitario = x.MontoUnitario
            }).ToList();

            var idUsuario = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
            var idDocumento = await _transaccionRepo.RegistrarEgresoCarritoConDocumentoAsync(
                model.IdTipoDocumento,
                model.Serie,
                model.Numero,
                model.FechaEmision,
                model.RucDni,
                model.RazonSocial,
                rutaArchivo,
                nombreArchivo,
                model.Motivo,
                idUsuario,
                detalles);

            HttpContext.Session.Remove(SessionKey);
            TempData["Success"] = "Operación confirmada exitosamente. Se descontó el inventario mediante transacción.";
            return RedirectToAction("Detalle", "Documento", new { id = idDocumento });
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.Items = carrito;
            model.TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true);
            return View(nameof(Index), model);
        }
    }

    private List<CarritoItemViewModel> ObtenerCarrito()
    {
        var json = HttpContext.Session.GetString(SessionKey);
        if (string.IsNullOrWhiteSpace(json)) return [];
        return JsonSerializer.Deserialize<List<CarritoItemViewModel>>(json) ?? [];
    }

    private void GuardarCarrito(List<CarritoItemViewModel> items)
    {
        HttpContext.Session.SetString(SessionKey, JsonSerializer.Serialize(items));
    }
}
