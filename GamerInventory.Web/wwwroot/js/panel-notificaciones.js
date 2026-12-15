$(function () {
    if (typeof signalR === "undefined") return;

    var $caja = $("#cajaNotificaciones");
    var $titulo = $("#tituloNotificacion");
    var $texto = $("#textoNotificacion");
    var $enlace = $("#enlaceNotificacion");

    $("#btnRecargarPanel").on("click", function () {
        window.location.reload();
    });

    var conexion = new signalR.HubConnectionBuilder()
        .withUrl("/hubs/notificaciones")
        .withAutomaticReconnect()
        .build();

    conexion.on("RecibirMovimiento", function (aviso) {
        if (!aviso) return;

        var esIngreso = aviso.tipo === "INGRESO";
        $caja.removeClass("d-none alert-info alert-success alert-primary")
            .addClass(esIngreso ? "alert-success" : "alert-primary");

        $titulo.text((esIngreso ? "Ingreso registrado" : "Venta registrada") + " (" + aviso.hora + "):");
        $texto.text(aviso.detalle + " Comprobante " + aviso.comprobante + ".");

        if (aviso.idDocumento) {
            $enlace.attr("href", "/Documento/Detalle/" + aviso.idDocumento).show();
        } else {
            $enlace.hide();
        }
    });

    conexion.start().catch(function () {
    });
});
