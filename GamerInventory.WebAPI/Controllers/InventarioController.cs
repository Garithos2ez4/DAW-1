using GamerInventory.WebAPI.Data;
using GamerInventory.WebAPI.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.WebAPI.Controllers;

[ApiController]
[Route("api/[controller]")]
public class InventarioController : ControllerBase
{
    private readonly IInventarioApiRepository _inventarioRepo;

    public InventarioController(IInventarioApiRepository inventarioRepo)
    {
        _inventarioRepo = inventarioRepo;
    }

    [HttpGet]
    public async Task<IActionResult> Listar([FromQuery] string? texto = null, [FromQuery] int? idCategoria = null, [FromQuery] bool soloStockBajo = false)
    {
        var lista = await _inventarioRepo.ListarAsync(texto, idCategoria, soloStockBajo);
        return Ok(lista);
    }

    [HttpGet("categorias")]
    public async Task<IActionResult> ListarCategorias()
    {
        var categorias = await _inventarioRepo.ListarCategoriasAsync();
        return Ok(categorias);
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> ActualizarMinimoUbicacion(int id, [FromBody] InventarioAjusteSolicitud solicitud)
    {
        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        try
        {
            await _inventarioRepo.ActualizarMinimoUbicacionAsync(id, solicitud.StockMinimo, solicitud.Ubicacion);
            return Ok(new { mensaje = "Inventario actualizado correctamente." });
        }
        catch (SqlException ex)
        {
            return BadRequest(new { mensaje = ex.Message });
        }
    }
}
