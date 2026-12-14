# GamerInventory

Sistema web de inventario y ventas para Comercial Lescano E.I.R.L., desarrollado con ASP.NET Core MVC (.NET 10), Bootstrap y SQL Server.

## Requisitos

- SDK de .NET 10.
- Visual Studio compatible con .NET 10 y la carga de trabajo ASP.NET y desarrollo web.
- SQL Server y SQL Server Management Studio (SSMS).

## 1. Descargar el proyecto

```powershell
git clone https://github.com/Garithos2ez4/DAW-1.git
cd DAW-1
```

## 2. Crear la base de datos

Abrir SSMS, conectarse al servidor y ejecutar el archivo `Database/BD_GamerInventory_Completo.sql`. Este script crea la base de datos `BD_GamerInventory`, las tablas, los datos de prueba y los procedimientos almacenados.

Si ya existe la base de datos, hacer una copia de seguridad antes de actualizar y ejecutar los scripts `03_StoredProcedures_CRUD.sql`, `04_StoredProcedures_Transacciones.sql` y `05_StoredProcedures_Reportes.sql`.

## 3. Configurar la conexión

Por defecto, el proyecto utiliza `localhost` con autenticación de Windows. Si la instancia es SQL Server Express, ejecutar desde la carpeta de la solución:

```powershell
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=.\SQLEXPRESS;Database=BD_GamerInventory;Integrated Security=True;Encrypt=True;TrustServerCertificate=True;" --project GamerInventory.Web
```

Para autenticación de SQL Server:

```powershell
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=localhost;Database=BD_GamerInventory;User Id=USUARIO;Password=CONTRASENA;Encrypt=True;TrustServerCertificate=True;" --project GamerInventory.Web
```

Cambiar el nombre del servidor y las credenciales según la instalación local. No guardar contraseñas personales en el repositorio.

## 4. Ejecutar la aplicación

Abrir `GamerInventory.slnx` en Visual Studio, seleccionar el perfil `https` y presionar F5.

También se puede ejecutar desde PowerShell:

```powershell
dotnet restore GamerInventory.slnx
dotnet dev-certs https --trust
dotnet run --project GamerInventory.Web --launch-profile https
```

Abrir https://localhost:7064.

## 5. Usuarios de prueba

| Perfil | Correo | Contraseña |
| --- | --- | --- |
| Administrador | admin@gamerstore.pe | `Admin123!` |
| Almacenero | almacen@gamerstore.pe | `Almacen123!` |
| Vendedor | vendedor@gamerstore.pe | `Vendedor123!` |
| Cliente | cliente@gamerstore.pe | `Cliente123!` |

## 6. Probar el sistema

1. Ingresar como administrador y registrar un producto con stock inicial de 0.
2. Registrar un ingreso de 5 unidades y verificar el inventario.
3. Ingresar como vendedor y realizar una venta de 2 unidades mediante el carrito.
4. Comprobar que el stock final sea de 3 unidades y revisar los reportes de inventario, documentos y Kardex.
5. Ingresar con los demás perfiles y comprobar sus permisos.
