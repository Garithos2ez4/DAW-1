using System.Security.Claims;
using System.Text.Json;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models.ViewModels;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Controllers;

[Authorize(Roles = "Administrador,Almacenero")]
public class RegistroProductoController : Controller
{
    private readonly CatalogoRepository _catalogoRepo;
    private readonly ProductoRepository _productoRepo;
    private readonly DocumentoTransaccionRepository _transaccionRepo;
    private readonly IArchivoService _archivoService;

    public RegistroProductoController(
        CatalogoRepository catalogoRepo,
        ProductoRepository productoRepo,
        DocumentoTransaccionRepository transaccionRepo,
        IArchivoService archivoService)
    {
        _catalogoRepo = catalogoRepo;
        _productoRepo = productoRepo;
        _transaccionRepo = transaccionRepo;
        _archivoService = archivoService;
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

        if (!ModelState.IsValid)
        {
            model.TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true);
            model.ProductosDisponibles = await _productoRepo.ListarAsync(null, null, true);
            return View(model);
        }

        try
        {
            string? rutaArchivo = null;
            string? nombreArchivo = null;
            if (model.ArchivoComprobante is { Length: > 0 })
            {
                (rutaArchivo, nombreArchivo) = await _archivoService.GuardarComprobanteAsync(model.ArchivoComprobante);
            }

            var idUsuario = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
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

            TempData["Success"] = "Ingreso de mercadería y comprobante registrados transaccionalmente.";
            return RedirectToAction("Detalle", "Documento", new { id = idDocumento });
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, ex.Message);
            model.TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(true);
            model.ProductosDisponibles = await _productoRepo.ListarAsync(null, null, true);
            return View(model);
        }
    }
}
