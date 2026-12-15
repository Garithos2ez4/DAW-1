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

[Authorize(Roles = "Administrador,Almacenero")]
public class RegistroProductoController : Controller
{
    private readonly CatalogoRepository _catalogoRepo;
    private readonly ProductoRepository _productoRepo;
    private readonly DocumentoTransaccionRepository _transaccionRepo;
    private readonly IArchivoService _archivoService;
    private readonly IHubContext<NotificacionesHub> _hubNotificaciones;

    public RegistroProductoController(
        CatalogoRepository catalogoRepo,
        ProductoRepository productoRepo,
        DocumentoTransaccionRepository transaccionRepo,
        IArchivoService archivoService,
        IHubContext<NotificacionesHub> hubNotificaciones)
    {
        _catalogoRepo = catalogoRepo;
        _productoRepo = productoRepo;
        _transaccionRepo = transaccionRepo;
        _archivoService = archivoService;
        _hubNotificaciones = hubNotificaciones;
    }

    [HttpGet]
    public async Task<IActionResult> Crear()
    {
        var vm = new IngresoRegistroViewModel
        {
            FechaEmision = DateTime.Today,
            TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true),
            ProductosDisponibles = await _productoRepo.ListarAsync(null, null, true)
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Crear(IngresoRegistroViewModel model)
    {
        List<DetalleLineaInput>? detalles = null;
        try
        {
            detalles = JsonSerializer.Deserialize<List<DetalleLineaInput>>(
                model.DetallesJson,
                new JsonSerializerOptions { PropertyNameCaseInsensitive = true });
        }
        catch
        {
            ModelState.AddModelError(string.Empty, "El detalle de productos tiene un formato inválido.");
        }

        if (detalles == null || detalles.Count == 0)
            ModelState.AddModelError(string.Empty, "Debe agregar al menos un producto al detalle del comprobante.");

        if (detalles is { Count: > 0 })
        {
            if (detalles.Count > 100 || detalles.Any(d => d == null || d.IdProducto <= 0 || d.Cantidad is < 1 or > 100000 || d.MontoUnitario is < 0 or > 999999.99m || decimal.Round(d.MontoUnitario, 2) != d.MontoUnitario))
                ModelState.AddModelError(string.Empty, "Detalle inválido: revise productos, cantidades y costos.");
            else if (detalles.Select(d => d.IdProducto).Distinct().Count() != detalles.Count)
                ModelState.AddModelError(string.Empty, "No repita productos en el detalle.");
        }
        if (!int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var idUsuario) || idUsuario <= 0)
            return Forbid();

        if (!ModelState.IsValid)
        {
            model.TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true);
            model.ProductosDisponibles = await _productoRepo.ListarAsync(null, null, true);
            return View(model);
        }

        string? rutaArchivo = null;
        try
        {
            string? nombreArchivo = null;
            if (model.ArchivoComprobante is { Length: > 0 })
            {
                (rutaArchivo, nombreArchivo) = await _archivoService.GuardarComprobanteAsync(model.ArchivoComprobante);
            }

            var idDocumento = await _transaccionRepo.RegistrarIngresoConDocumentoAsync(
                model.IdTipoDocumento,
                model.Serie,
                model.Numero,
                model.FechaEmision,
                model.RucDni,
                model.RazonSocial,
                rutaArchivo,
                nombreArchivo,
                model.Observacion,
                idUsuario,
                detalles!);

            try
            {
                var cantidadTotal = detalles!.Sum(x => x.Cantidad);
                await _hubNotificaciones.Clients.Group("panel").SendAsync("RecibirMovimiento", new
                {
                    tipo = "INGRESO",
                    idDocumento,
                    comprobante = $"{model.Serie}-{model.Numero}",
                    detalle = $"Nuevo ingreso de {model.RazonSocial} ({cantidadTotal} unidad(es)).",
                    hora = DateTime.Now.ToString("HH:mm:ss")
                });
            }
            catch
            {
            }

            TempData["Success"] = "Ingreso de mercadería y comprobante registrados transaccionalmente.";
            return RedirectToAction("Detalle", "Documento", new { id = idDocumento });
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            if (ex is SqlException sql && (sql.Number >= 50000 || sql.Number is 2601 or 2627 or 547 or 8115 or 1205))
                _archivoService.IntentarEliminar(rutaArchivo);
            ModelState.AddModelError(string.Empty, ex.Message);
            model.TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true);
            model.ProductosDisponibles = await _productoRepo.ListarAsync(null, null, true);
            return View(model);
        }
    }
}
