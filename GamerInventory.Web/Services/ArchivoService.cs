using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Configuration;

namespace GamerInventory.Web.Services;

public interface IArchivoService
{
    Task<(string RutaRelativa, string NombreOriginal)> GuardarComprobanteAsync(IFormFile archivo);
    Task<string> GuardarImagenProductoAsync(IFormFile archivo);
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

    public ArchivoService(IWebHostEnvironment env, IConfiguration configuration)
    {
        _env = env;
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

        var carpetaDestino = Path.Combine(_env.WebRootPath, "uploads", subCarpeta);
        Directory.CreateDirectory(carpetaDestino);

        var nombreUnico = $"{Guid.NewGuid():N}{extension.ToLowerInvariant()}";
        var rutaFisica = Path.Combine(carpetaDestino, nombreUnico);

        await using var stream = new FileStream(rutaFisica, FileMode.Create);
        await archivo.CopyToAsync(stream);

        var rutaRelativa = $"/uploads/{subCarpeta}/{nombreUnico}";
        return (rutaRelativa, Path.GetFileName(archivo.FileName));
    }
}
