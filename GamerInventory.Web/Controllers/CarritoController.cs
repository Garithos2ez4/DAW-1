using System.Security.Claims;
using System.Text.Json;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Hubs;
using GamerInventory.Web.Models.ViewModels;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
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
    private readonly IHubContext<NotificacionesHub> _hubNotificaciones;

    public CarritoController(
        ProductoRepository productoRepo,
        CatalogoRepository catalogoRepo,
        DocumentoTransaccionRepository transaccionRepo,
        IArchivoService archivoService,
        IHubContext<NotificacionesHub> hubNotificaciones)
    {
        _productoRepo = productoRepo;
        _catalogoRepo = catalogoRepo;
        _transaccionRepo = transaccionRepo;
        _archivoService = archivoService;
        _hubNotificaciones = hubNotificaciones;
    }

    [HttpGet]
    public async Task<IActionResult> Catalogo(string? texto, int? idCategoria)
    {
        ViewBag.Texto = texto;
        ViewBag.IdCategoria = idCategoria;
        ViewBag.Categorias = (await _catalogoRepo.ListarCategoriasAsync()).Where(c => c.Estado).ToList();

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
            Numero = DateTime.Now.ToString("yyyyMMddHHmmssfff", System.Globalization.CultureInfo.InvariantCulture)
                     + Random.Shared.Next(1000).ToString("D3", System.Globalization.CultureInfo.InvariantCulture),
            RazonSocial = User.Identity?.Name ?? string.Empty
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AgregarItem(int idProducto, int cantidad = 1)
    {
        if (!ModelState.IsValid || idProducto <= 0 || cantidad <= 0)
            return Json(new { ok = false, mensaje = "Selecciona un producto y una cantidad entera mayor a cero." });

        var producto = await _productoRepo.ObtenerPorIdAsync(idProducto);
        if (producto == null || !producto.Estado)
            return Json(new { ok = false, mensaje = "El producto no está disponible." });

        if (producto.StockActual <= 0)
            return Json(new { ok = false, mensaje = $"'{producto.Nombre}' se encuentra agotado." });

        var carrito = ObtenerCarrito();
        var existente = carrito.FirstOrDefault(x => x.IdProducto == idProducto);
        var nuevaCantidad = (long)(existente?.Cantidad ?? 0) + cantidad;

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
            existente.Cantidad = (int)nuevaCantidad;
            existente.StockDisponible = producto.StockActual;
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
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ActualizarCantidad(int idProducto, int cantidad)
    {
        if (!ModelState.IsValid || idProducto <= 0 || cantidad < 0)
            return Json(new { ok = false, mensaje = "La cantidad ingresada no es válida." });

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
        if (producto == null || !producto.Estado || cantidad > producto.StockActual)
        {
            var disp = producto?.Estado == true ? producto.StockActual : 0;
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
            stockDisponible = item.StockDisponible,
            subTotal = carrito.Sum(x => x.SubTotal)
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult EliminarItem(int idProducto)
    {
        if (!ModelState.IsValid || idProducto <= 0)
            return Json(new { ok = false, mensaje = "El producto seleccionado no es válido." });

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
    [ValidateAntiForgeryToken]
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

        if (model.IdTipoDocumento > 0)
        {
            var tipo = await _catalogoRepo.ObtenerTipoDocumentoPorIdAsync(model.IdTipoDocumento);
            if (tipo == null || !tipo.Estado)
                ModelState.AddModelError(nameof(model.IdTipoDocumento), "Seleccione un tipo de documento activo.");
        }

        foreach (var item in carrito)
        {
            var producto = await _productoRepo.ObtenerPorIdAsync(item.IdProducto);
            if (producto == null || !producto.Estado || producto.StockActual < item.Cantidad)
            {
                ModelState.AddModelError(string.Empty, $"'{item.NombreProducto}' ya no tiene la disponibilidad solicitada. Actualice el carrito.");
                continue;
            }
            item.StockDisponible = producto.StockActual;
        }
        GuardarCarrito(carrito);

        if (!ModelState.IsValid)
        {
            model.Items = carrito;
            model.TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true);
            return View(nameof(Index), model);
        }

        if (!int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var idUsuario) || idUsuario <= 0)
            return Forbid();

        string? rutaArchivo = null;
        try
        {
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

            try
            {
                var cantidadTotal = carrito.Sum(x => x.Cantidad);
                await _hubNotificaciones.Clients.Group("panel").SendAsync("RecibirMovimiento", new
                {
                    tipo = "EGRESO",
                    idDocumento,
                    comprobante = $"{model.Serie}-{model.Numero}",
                    detalle = $"Nueva venta registrada para {model.RazonSocial} ({cantidadTotal} unidad(es)).",
                    hora = DateTime.Now.ToString("HH:mm:ss")
                });
            }
            catch
            {
            }

            TempData["Success"] = "Operación confirmada exitosamente. Se descontó el inventario mediante transacción.";
            return RedirectToAction("Detalle", "Documento", new { id = idDocumento });
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            if (ex is SqlException sql && (sql.Number >= 50000 || sql.Number is 2601 or 2627 or 547 or 8115 or 1205))
                _archivoService.IntentarEliminar(rutaArchivo);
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
