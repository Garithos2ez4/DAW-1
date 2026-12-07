(() => {
    "use strict";
    const raiz = document.querySelector("[data-compras-catalogo]");
    if (!raiz) return;
    const compras = window.GamerCompras;
    const token = raiz.querySelector('input[name="__RequestVerificationToken"]').value;
    let ocupado = false;
    let versionConteo = 0;

    async function cargarConteo() {
        const version = versionConteo;
        try {
            const respuesta = await compras.solicitar(raiz.dataset.conteoUrl);
            if (version === versionConteo) compras.actualizarConteo(raiz, respuesta.totalItems);
        } catch {
            // El catálogo sigue disponible aunque falle el contador inicial.
            if (version === versionConteo) raiz.querySelector("[data-compras-conteo]").textContent = "—";
        }
    }

    raiz.querySelectorAll("[data-compras-agregar]").forEach(formulario => {
        formulario.addEventListener("submit", async evento => {
            evento.preventDefault();
            if (ocupado || !formulario.reportValidity()) return;
            const input = formulario.querySelector('input[name="cantidad"]');
            const cantidad = input.valueAsNumber;
            if (!Number.isInteger(cantidad) || cantidad < 1) return;
            ocupado = true;
            versionConteo++;
            const desbloquear = compras.bloquear(raiz, "[data-compras-agregar] input, [data-compras-agregar] button");
            try {
                const respuesta = await compras.solicitar(raiz.dataset.agregarUrl, {
                    idProducto: formulario.dataset.productoId,
                    cantidad: cantidad,
                    __RequestVerificationToken: token
                });
                compras.mensaje(raiz, respuesta.mensaje || "No se pudo agregar el producto.", respuesta.ok === true);
                if (respuesta.ok) compras.actualizarConteo(raiz, respuesta.totalItems);
            } catch (error) {
                compras.mensaje(raiz, error.message, false);
            } finally {
                desbloquear();
                ocupado = false;
            }
        });
    });
    cargarConteo();
    window.addEventListener("pageshow", evento => { if (evento.persisted) cargarConteo(); });
})();
