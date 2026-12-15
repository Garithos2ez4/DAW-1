using GamerInventory.Web.Data;
using GamerInventory.Web.Data.Repositories;
using GamerInventory.Web.Hubs;
using GamerInventory.Web.Services;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authentication;
using System.Security.Claims;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();
builder.Services.AddSignalR();

builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Account/Login";
        options.AccessDeniedPath = "/Account/AccessDenied";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
        options.SlidingExpiration = true;
        options.Cookie.HttpOnly = true;
        options.Events.OnValidatePrincipal = async contexto =>
        {
            var repo = contexto.HttpContext.RequestServices.GetRequiredService<UsuarioRepository>();
            var id = contexto.Principal?.FindFirstValue(ClaimTypes.NameIdentifier);
            var usuario = int.TryParse(id, out var uid) ? await repo.ObtenerPorIdAsync(uid) : null;
            if (usuario == null || !usuario.Estado || usuario.NombreRol != contexto.Principal?.FindFirstValue(ClaimTypes.Role))
            {
                contexto.RejectPrincipal();
                contexto.HttpContext.Session.Clear();
                await contexto.HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
            }
        };
    });

builder.Services.AddAuthorization();

builder.Services.AddDistributedMemoryCache();
builder.Services.AddSession(options =>
{
    options.IdleTimeout = TimeSpan.FromHours(2);
    options.Cookie.HttpOnly = true;
    options.Cookie.IsEssential = true;
});

// Infraestructura y Servicios
builder.Services.AddSingleton<IDbConnectionFactory, SqlConnectionFactory>();
builder.Services.AddScoped<IPasswordService, PasswordService>();
builder.Services.AddScoped<IArchivoService, ArchivoService>();

// Repositorios (100% Stored Procedures)
builder.Services.AddScoped<UsuarioRepository>();
builder.Services.AddScoped<CatalogoRepository>();
builder.Services.AddScoped<ProductoRepository>();
builder.Services.AddScoped<InventarioRepository>();
builder.Services.AddScoped<DocumentoTransaccionRepository>();
builder.Services.AddScoped<ReporteRepository>();

var app = builder.Build();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}

app.UseHttpsRedirection();
app.Use(async (context, next) =>
{
    if (context.Request.Path.StartsWithSegments("/uploads/documentos", StringComparison.OrdinalIgnoreCase))
    {
        context.Response.StatusCode = StatusCodes.Status404NotFound;
        return;
    }
    await next(context);
});
app.UseStaticFiles();

app.UseRouting();

app.UseSession();
app.UseAuthentication();
app.UseAuthorization();

app.MapHub<NotificacionesHub>("/hubs/notificaciones");

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

app.Run();
