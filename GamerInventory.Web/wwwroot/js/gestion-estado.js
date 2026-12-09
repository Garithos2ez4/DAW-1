// Manejo de activacion y desactivacion por AJAX en tablas administrativas
document.addEventListener("DOMContentLoaded", function () {
    const contenedor = document.querySelector("[data-gestion-tabla]");
    if (!contenedor) return;

    const urlEstado = contenedor.getAttribute("data-url-estado");
    const alerta = document.getElementById("alertaEstado");
    const tokenInput = contenedor.querySelector('input[name="__RequestVerificationToken"]');

    function mostrarMensaje(texto, esOk) {
        if (!alerta) return;
        alerta.textContent = texto;
        alerta.classList.remove("d-none", "alert-success", "alert-danger");
        alerta.classList.add(esOk ? "alert-success" : "alert-danger");
    }

    contenedor.addEventListener("click", async function (ev) {
        const boton = ev.target.closest("[data-btn-estado]");
        if (!boton || !urlEstado) return;

        const id = boton.getAttribute("data-id");
        const activoActual = boton.getAttribute("data-estado-actual") === "true";
        const nuevoEstado = !activoActual;

        boton.disabled = true;

        try {
            const parametros = new URLSearchParams();
            parametros.append("id", id);
            parametros.append("estado", nuevoEstado);

            const headers = {
                "Accept": "application/json",
                "X-Requested-With": "XMLHttpRequest"
            };

            if (tokenInput && tokenInput.value) {
                headers["RequestVerificationToken"] = tokenInput.value;
            }

            const resp = await fetch(urlEstado, {
                method: "POST",
                credentials: "same-origin",
                headers: headers,
                body: parametros
            });

            if (!resp.ok) {
                throw new Error("No se pudo actualizar el estado. Intenta recargar la página.");
            }

            const data = await resp.json();
            if (!data.ok) {
                mostrarMensaje(data.mensaje || "No se pudo completar el cambio.", false);
                return;
            }

            // Actualizar fila en pantalla sin recargar
            const fila = boton.closest("tr");
            const badge = fila ? fila.querySelector("[data-badge-estado]") : null;

            if (badge) {
                badge.textContent = nuevoEstado ? "Activo" : "Inactivo";
                badge.classList.toggle("bg-success", nuevoEstado);
                badge.classList.toggle("bg-danger", !nuevoEstado);
            }

            boton.setAttribute("data-estado-actual", nuevoEstado ? "true" : "false");
            boton.textContent = nuevoEstado ? "Desactivar" : "Activar";
            boton.classList.toggle("btn-outline-danger", nuevoEstado);
            boton.classList.toggle("btn-outline-success", !nuevoEstado);

            mostrarMensaje(data.mensaje || "Estado actualizado.", true);
        } catch (err) {
            mostrarMensaje(err.message || "Error de conexión al actualizar estado.", false);
        } finally {
            boton.disabled = false;
        }
    });
});
