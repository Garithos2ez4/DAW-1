using System.Diagnostics;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GamerInventory.Web.Controllers;

[Authorize]
public class HomeController : Controller
{
    private readonly ReporteRepository _reporteRepo;

    public HomeController(ReporteRepository reporteRepo)
    {
        _reporteRepo = reporteRepo;
    }

    public async Task<IActionResult> Index()
    {
        if (User.IsInRole("Cliente"))
            return RedirectToAction("Catalogo", "Carrito");

        var dashboard = await _reporteRepo.ObtenerDashboardResumenAsync();
        return View(dashboard);
    }

    [AllowAnonymous]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        return View(new ErrorViewModel
        {
            RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier
        });
    }
}
