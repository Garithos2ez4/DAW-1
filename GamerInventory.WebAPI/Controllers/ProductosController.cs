using GamerInventory.WebAPI.Data;
using GamerInventory.WebAPI.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace GamerInventory.WebAPI.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ProductosController : ControllerBase
{
    private readonly IProductoApiRepository _productoRepo;

    public ProductosController(IProductoApiRepository productoRepo)
    {
        _productoRepo = productoRepo;
    }

    [HttpGet]
    public async Task<IActionResult> Listar([FromQuery] string? texto = null, [FromQuery] int? idCategoria = null, [FromQuery] bool? soloActivos = null)
    {
        var productos = await _productoRepo.ListarAsync(texto, idCategoria, soloActivos);
        return Ok(productos);
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> ObtenerPorId(int id)
    {
        var producto = await _productoRepo.ObtenerPorIdAsync(id);
        if (producto == null)
            return NotFound(new { mensaje = "Producto no encontrado." });

        return Ok(producto);
    }

    [HttpPost]
    public async Task<IActionResult> Crear([FromBody] ProductoCrearSolicitud solicitud)
    {
        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        try
        {
            var idNuevo = await _productoRepo.InsertarAsync(solicitud);
            var creado = await _productoRepo.ObtenerPorIdAsync(idNuevo);
            return CreatedAtAction(nameof(ObtenerPorId), new { id = idNuevo }, creado);
        }
        catch (SqlException ex)
        {
            return BadRequest(new { mensaje = ex.Message });
        }
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Actualizar(int id, [FromBody] ProductoActualizarSolicitud solicitud)
    {
        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        var existente = await _productoRepo.ObtenerPorIdAsync(id);
        if (existente == null)
            return NotFound(new { mensaje = "Producto no encontrado." });

        try
        {
            await _productoRepo.ActualizarAsync(id, solicitud);
            var actualizado = await _productoRepo.ObtenerPorIdAsync(id);
            return Ok(actualizado);
        }
        catch (SqlException ex)
        {
            return BadRequest(new { mensaje = ex.Message });
        }
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Eliminar(int id)
    {
        var existente = await _productoRepo.ObtenerPorIdAsync(id);
        if (existente == null)
            return NotFound(new { mensaje = "Producto no encontrado." });

        try
        {
            await _productoRepo.EliminarAsync(id);
            return Ok(new { mensaje = "Producto eliminado o desactivado correctamente." });
        }
        catch (SqlException ex)
        {
            return BadRequest(new { mensaje = ex.Message });
        }
    }
}
