using GamerInventory.WebAPI.Data;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

builder.Services.AddCors(opciones =>
{
    opciones.AddPolicy("PermitirWeb", politica =>
    {
        politica.WithOrigins("https://localhost:7064", "http://localhost:5211")
                .AllowAnyHeader()
                .AllowAnyMethod();
    });
});

builder.Services.AddSingleton<IConexionSql, ConexionSql>();
builder.Services.AddScoped<IProductoApiRepository, ProductoApiRepository>();
builder.Services.AddScoped<IInventarioApiRepository, InventarioApiRepository>();

var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseHttpsRedirection();
app.UseCors("PermitirWeb");
app.UseAuthorization();
app.MapControllers();

app.Run();
