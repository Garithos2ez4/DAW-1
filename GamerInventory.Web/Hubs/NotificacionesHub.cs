using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace GamerInventory.Web.Hubs;

[Authorize(Roles = "Administrador,Almacenero,Vendedor")]
public class NotificacionesHub : Hub
{
    public override async Task OnConnectedAsync()
    {
        await Groups.AddToGroupAsync(Context.ConnectionId, "panel");
        await base.OnConnectedAsync();
    }
}
