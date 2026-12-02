using System.Security.Claims;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.Web.Controllers;

[Authorize]
public class DocumentoController : Controller
{
    private readonly DocumentoTransaccionRepository _transaccionRepo;
    private readonly IArchivoService _archivoService;

    public DocumentoController(DocumentoTransaccionRepository transaccionRepo, IArchivoService archivoService)
    {
        _transaccionRepo = transaccionRepo;
        _archivoService = archivoService;
    }

    [HttpGet]
    public async Task<IActionResult> Detalle(int id)
    {
        var vm = await _transaccionRepo.ObtenerConDetalleAsync(id);
        if (vm == null) return NotFound();

        if (User.IsInRole("Cliente"))
        {
            var idUsuario = int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var uid) ? uid : 0;
            if (vm.Cabecera.IdUsuario != idUsuario)
                return Forbid();
        }

        return View(vm);
    }

    [Authorize(Roles = "Administrador,Almacenero,Vendedor")]
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> SubirArchivo(int idDocumento, IFormFile? archivo)
    {
        if (archivo == null || archivo.Length == 0)
        {
            TempData["Error"] = "Seleccione un archivo PDF, JPG o PNG para adjuntar.";
            return RedirectToAction(nameof(Detalle), new { id = idDocumento });
        }

        try
        {
            var (ruta, nombre) = await _archivoService.GuardarComprobanteAsync(archivo);
            await _transaccionRepo.ActualizarArchivoAsync(idDocumento, ruta, nombre);
            TempData["Success"] = $"Archivo '{nombre}' adjuntado correctamente al comprobante.";
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            TempData["Error"] = ex.Message;
        }

        return RedirectToAction(nameof(Detalle), new { id = idDocumento });
    }
}
