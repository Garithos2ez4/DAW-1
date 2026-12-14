using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Configuration;

namespace GamerInventory.Web.Services;

public interface IArchivoService
{
    Task<(string RutaRelativa, string NombreOriginal)> GuardarComprobanteAsync(IFormFile archivo);
    Task<string> GuardarImagenProductoAsync(IFormFile archivo);
    void IntentarEliminar(string? rutaRelativa);
}

public class ArchivoService : IArchivoService
{
    private static readonly HashSet<string> ExtensionesComprobante = new(StringComparer.OrdinalIgnoreCase)
    {
        ".pdf", ".jpg", ".jpeg", ".png"
    };

    private static readonly HashSet<string> ExtensionesImagen = new(StringComparer.OrdinalIgnoreCase)
    {
        ".jpg", ".jpeg", ".png", ".webp"
    };

    private readonly IWebHostEnvironment _env;
    private readonly long _maxBytes;
    private readonly ILogger<ArchivoService> _logger;

    public ArchivoService(IWebHostEnvironment env, IConfiguration configuration, ILogger<ArchivoService> logger)
    {
        _env = env;
        _logger = logger;
        var maxMb = configuration.GetValue<int?>("Uploads:MaxFileSizeMB") ?? 5;
        _maxBytes = maxMb * 1024L * 1024L;
    }

    public Task<(string RutaRelativa, string NombreOriginal)> GuardarComprobanteAsync(IFormFile archivo)
    {
        return GuardarArchivoAsync(
            archivo,
            ExtensionesComprobante,
            "documentos",
            "Formato no permitido. Solo se aceptan archivos PDF, JPG o PNG.");
    }

    public async Task<string> GuardarImagenProductoAsync(IFormFile archivo)
    {
        var (rutaRelativa, _) = await GuardarArchivoAsync(
            archivo,
            ExtensionesImagen,
            "productos",
            "Formato de imagen no permitido. Solo se aceptan archivos JPG, PNG o WEBP.");
        return rutaRelativa;
    }

    public void IntentarEliminar(string? rutaRelativa)
    {
        if (string.IsNullOrWhiteSpace(rutaRelativa)) return;
        var nombre = Path.GetFileName(rutaRelativa);
        if (!Guid.TryParseExact(Path.GetFileNameWithoutExtension(nombre), "N", out _)) return;
        var ruta = rutaRelativa.StartsWith("/privado/documentos/", StringComparison.Ordinal)
            ? Path.Combine(_env.ContentRootPath, "App_Data", "documentos", nombre)
            : rutaRelativa.StartsWith("/uploads/productos/", StringComparison.Ordinal)
                ? Path.Combine(_env.WebRootPath, "uploads", "productos", nombre) : null;
        if (ruta == null) return;
        try { File.Delete(ruta); }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        { _logger.LogWarning(ex, "No se pudo limpiar un archivo de una operación rechazada."); }
    }

    private static bool FirmaValida(string extension, ReadOnlySpan<byte> b) => extension switch
    {
        ".pdf" => b.StartsWith("%PDF-"u8),
        ".jpg" or ".jpeg" => b.Length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF,
        ".png" => b.StartsWith(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 }),
        ".webp" => b.Length >= 12 && b[..4].SequenceEqual("RIFF"u8) && b[8..12].SequenceEqual("WEBP"u8),
        _ => false
    };

    private async Task<(string RutaRelativa, string NombreOriginal)> GuardarArchivoAsync(
        IFormFile archivo,
        HashSet<string> extensionesPermitidas,
        string subCarpeta,
        string mensajeFormato)
    {
        if (archivo == null || archivo.Length == 0)
            throw new InvalidOperationException("El archivo seleccionado está vacío.");

        if (archivo.Length > _maxBytes)
            throw new InvalidOperationException($"El archivo excede el tamaño máximo permitido ({_maxBytes / (1024 * 1024)} MB).");

        var extension = Path.GetExtension(archivo.FileName);
        if (string.IsNullOrWhiteSpace(extension) || !extensionesPermitidas.Contains(extension))
            throw new InvalidOperationException(mensajeFormato);

        var cabecera = new byte[12];
        await using (var origen = archivo.OpenReadStream())
        {
            var leidos = await origen.ReadAtLeastAsync(cabecera, cabecera.Length, throwOnEndOfStream: false);
            if (!FirmaValida(extension.ToLowerInvariant(), cabecera.AsSpan(0, leidos)))
                throw new InvalidOperationException("El contenido del archivo no coincide con su formato.");
        }
        var carpetaDestino = subCarpeta == "documentos"
            ? Path.Combine(_env.ContentRootPath, "App_Data", "documentos")
            : Path.Combine(_env.WebRootPath, "uploads", subCarpeta);
        Directory.CreateDirectory(carpetaDestino);

        var nombreUnico = $"{Guid.NewGuid():N}{extension.ToLowerInvariant()}";
        var rutaFisica = Path.Combine(carpetaDestino, nombreUnico);

        try
        {
            await using var stream = new FileStream(rutaFisica, FileMode.CreateNew);
            await archivo.CopyToAsync(stream);
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            try { File.Delete(rutaFisica); }
            catch (Exception limpieza) when (limpieza is IOException or UnauthorizedAccessException) { _logger.LogWarning(limpieza, "No se pudo limpiar un archivo parcial."); }
            throw new InvalidOperationException("No se pudo guardar el archivo en el servidor.", ex);
        }

        var rutaRelativa = subCarpeta == "documentos" ? $"/privado/documentos/{nombreUnico}" : $"/uploads/{subCarpeta}/{nombreUnico}";
        return (rutaRelativa, Path.GetFileName(archivo.FileName));
    }
}
