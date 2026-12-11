$(function () {
    var $contenedor = $("[data-gestion-tabla]");
    if ($contenedor.length === 0) return;

    var urlEstado = $contenedor.data("url-estado");
    var $alerta = $("#alertaEstado");
    var token = $contenedor.find('input[name="__RequestVerificationToken"]').val();

    function mostrarMensaje(texto, esOk) {
        if ($alerta.length === 0) return;
        $alerta.text(texto)
            .removeClass("d-none alert-success alert-danger")
            .addClass(esOk ? "alert-success" : "alert-danger");
    }

    $contenedor.on("click", "[data-btn-estado]", function () {
        var $btn = $(this);
        if (!urlEstado) return;

        var id = $btn.data("id");
        var activoActual = String($btn.data("estado-actual")) === "true";
        var nuevoEstado = !activoActual;

        $btn.prop("disabled", true);

        $.ajax({
            url: urlEstado,
            type: "POST",
            data: { id: id, estado: nuevoEstado },
            headers: token ? { "RequestVerificationToken": token } : {},
            success: function (data) {
                if (!data || !data.ok) {
                    mostrarMensaje((data && data.mensaje) ? data.mensaje : "No se pudo completar el cambio.", false);
                    return;
                }

                var $badge = $btn.closest("tr").find("[data-badge-estado]");
                $badge.text(nuevoEstado ? "Activo" : "Inactivo")
                    .toggleClass("bg-success", nuevoEstado)
                    .toggleClass("bg-danger", !nuevoEstado);

                $btn.data("estado-actual", nuevoEstado)
                    .attr("data-estado-actual", nuevoEstado ? "true" : "false")
                    .text(nuevoEstado ? "Desactivar" : "Activar")
                    .toggleClass("btn-outline-danger", nuevoEstado)
                    .toggleClass("btn-outline-success", !nuevoEstado);

                mostrarMensaje(data.mensaje || "Estado actualizado.", true);
            },
            error: function () {
                mostrarMensaje("No se pudo actualizar el estado. Intenta recargar la página.", false);
            },
            complete: function () {
                $btn.prop("disabled", false);
            }
        });
    });
});
