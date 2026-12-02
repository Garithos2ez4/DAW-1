using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GamerInventory.Web.Controllers;

[Authorize(Roles = "Administrador,Almacenero,Vendedor")]
public class ReporteController : Controller
{
    private readonly ReporteRepository _reporteRepo;
    private readonly CatalogoRepository _catalogoRepo;
    private readonly ProductoRepository _productoRepo;

    public ReporteController(
        ReporteRepository reporteRepo,
        CatalogoRepository catalogoRepo,
        ProductoRepository productoRepo)
    {
        _reporteRepo = reporteRepo;
        _catalogoRepo = catalogoRepo;
        _productoRepo = productoRepo;
    }

    [HttpGet]
    public async Task<IActionResult> Inventario(
        string? texto, int? idCategoria, string estadoStock = "TODOS", int page = 1, int pageSize = 8)
    {
        var vm = new ReporteInventarioVM
        {
            Texto = texto,
            IdCategoria = idCategoria,
            EstadoStock = estadoStock,
            Categorias = await _catalogoRepo.ListarCategoriasAsync(),
            Resultado = await _reporteRepo.ObtenerInventarioPaginadoAsync(texto, idCategoria, estadoStock, page, pageSize)
        };
        return View(vm);
    }

    [HttpGet]
    public async Task<IActionResult> Documentos(
        int? idTipoDocumento, string? tipoOperacion, DateTime? fechaInicio, DateTime? fechaFin,
        string? serieNumero, int page = 1, int pageSize = 8)
    {
        var vm = new ReporteDocumentosVM
        {
            IdTipoDocumento = idTipoDocumento,
            TipoOperacion = tipoOperacion,
            FechaInicio = fechaInicio,
            FechaFin = fechaFin,
            SerieNumero = serieNumero,
            TiposDocumento = await _catalogoRepo.ListarTiposDocumentoAsync(),
            Resultado = await _reporteRepo.ObtenerDocumentosPaginadoAsync(
                idTipoDocumento, tipoOperacion, fechaInicio, fechaFin, serieNumero, page, pageSize)
        };
        return View(vm);
    }

    [HttpGet]
    public async Task<IActionResult> Kardex(
        int? idProducto = null, string tipoMovimiento = "TODOS", DateTime? fechaInicio = null, DateTime? fechaFin = null,
        int page = 1, int pageSize = 10)
    {
        var vm = new ReporteKardexVM
        {
            IdProducto = idProducto,
            TipoMovimiento = tipoMovimiento,
            FechaInicio = fechaInicio,
            FechaFin = fechaFin,
            Productos = await _productoRepo.ListarAsync(),
            Resultado = await _reporteRepo.ObtenerKardexPaginadoAsync(
                idProducto, tipoMovimiento, fechaInicio, fechaFin, page, pageSize)
        };
        return View(vm);
    }
}
