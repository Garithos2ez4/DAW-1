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
    private readonly IWebHostEnvironment _env;

    public DocumentoController(DocumentoTransaccionRepository transaccionRepo, IArchivoService archivoService, IWebHostEnvironment env)
    {
        _transaccionRepo = transaccionRepo;
        _archivoService = archivoService;
        _env = env;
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

    [HttpGet]
    public async Task<IActionResult> Descargar(int id)
    {
        var vm = await _transaccionRepo.ObtenerConDetalleAsync(id);
        if (vm == null) return NotFound();
        if (User.IsInRole("Cliente") && User.FindFirstValue(ClaimTypes.NameIdentifier) != vm.Cabecera.IdUsuario.ToString())
            return Forbid();
        var ruta = vm.Cabecera.RutaArchivo;
        if (string.IsNullOrWhiteSpace(ruta)) return NotFound();
        var nombre = Path.GetFileName(ruta);
        var extension = Path.GetExtension(nombre).ToLowerInvariant();
        var tipo = extension switch
        {
            ".pdf" => "application/pdf", ".jpg" or ".jpeg" => "image/jpeg", ".png" => "image/png", _ => null
        };
        if (tipo == null || string.IsNullOrWhiteSpace(nombre)) return NotFound();
        var archivo = ruta.StartsWith("/privado/documentos/", StringComparison.Ordinal)
            ? Path.Combine(_env.ContentRootPath, "App_Data", "documentos", nombre)
            : ruta.StartsWith("/uploads/documentos/", StringComparison.OrdinalIgnoreCase)
                ? Path.Combine(_env.WebRootPath, "uploads", "documentos", nombre) : null;
        if (archivo == null || !System.IO.File.Exists(archivo)) return NotFound();
        Response.Headers["Cache-Control"] = "private, no-store";
        Response.Headers["X-Content-Type-Options"] = "nosniff";
        return PhysicalFile(archivo, tipo, Path.GetFileName(vm.Cabecera.NombreArchivo ?? nombre));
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

        if (await _transaccionRepo.ObtenerConDetalleAsync(idDocumento) == null) return NotFound();
        string? rutaNueva = null;
        try
        {
            var (ruta, nombre) = await _archivoService.GuardarComprobanteAsync(archivo);
            rutaNueva = ruta;
            await _transaccionRepo.ActualizarArchivoAsync(idDocumento, ruta, nombre);
            TempData["Success"] = $"Archivo '{nombre}' adjuntado correctamente al comprobante.";
        }
        catch (Exception ex) when (ex is SqlException || ex is InvalidOperationException)
        {
            if (ex is SqlException sql && (sql.Number >= 50000 || sql.Number is 2601 or 2627 or 547 or 8115 or 1205))
                _archivoService.IntentarEliminar(rutaNueva);
            TempData["Error"] = ex.Message;
        }

        return RedirectToAction(nameof(Detalle), new { id = idDocumento });
    }
}
