// Funciones compartidas exclusivamente por el módulo de compras.
(() => {
    "use strict";
    const formato = new Intl.NumberFormat("es-PE", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
    const moneda = valor => `S/ ${formato.format(Number(valor))}`;

    function mensaje(raiz, texto, exito) {
        const alerta = raiz.querySelector("[data-compras-mensaje]");
        if (!alerta) return;
        alerta.textContent = texto;
        alerta.classList.toggle("alert-success", exito);
        alerta.classList.toggle("alert-danger", !exito);
        alerta.hidden = false;
    }

    async function solicitar(url, datos) {
        if (!url) throw new Error("La ruta de la operación no está disponible.");
        const opciones = { credentials: "same-origin", headers: { "Accept": "application/json", "X-Requested-With": "XMLHttpRequest" } };
        if (datos) {
            opciones.method = "POST";
            opciones.body = new URLSearchParams(datos);
        }
        const respuesta = await fetch(url, opciones);
        if (respuesta.redirected || respuesta.status === 401 || respuesta.status === 403) {
            throw new Error("Tu sesión no permite esta operación. Vuelve a iniciar sesión.");
        }
        if (respuesta.status === 400) {
            throw new Error("No se pudo validar la solicitud. Actualiza la página y vuelve a intentarlo.");
        }
        if (!respuesta.ok) throw new Error("No se pudo completar la operación. Verifica el estado del carrito antes de reintentar.");
        if (!(respuesta.headers.get("content-type") || "").includes("application/json")) {
            throw new Error("La respuesta del servidor no es válida. Actualiza la página.");
        }
        return await respuesta.json();
    }

    function actualizarConteo(raiz, cantidad) {
        raiz.querySelectorAll("[data-compras-conteo]").forEach(elemento => { elemento.textContent = cantidad; });
        // Permite que el Layout general escuche el cambio sin modificarlo desde este módulo.
        document.dispatchEvent(new CustomEvent("gamerinventory:carrito-actualizado", { detail: { totalItems: cantidad } }));
    }

    function bloquear(raiz, selector) {
        const controles = [...raiz.querySelectorAll(selector)].filter(control => !control.disabled);
        controles.forEach(control => { control.disabled = true; });
        return () => controles.forEach(control => { control.disabled = false; });
    }

    document.querySelectorAll("[data-compras-imagen]").forEach(imagen => {
        const ocultar = () => { imagen.hidden = true; };
        imagen.addEventListener("error", ocultar);
        if (imagen.complete && imagen.naturalWidth === 0) ocultar();
    });

    document.querySelectorAll("[data-compras-archivo]").forEach(input => {
        input.addEventListener("change", () => {
            input.setCustomValidity("");
            const archivo = input.files[0];
            if (!archivo) return;
            if (!/\.(pdf|jpe?g|png)$/i.test(archivo.name)) {
                input.setCustomValidity("Solo se permiten archivos PDF, JPG o PNG.");
            } else if (archivo.size === 0 || archivo.size > Number(input.dataset.maxBytes)) {
                input.setCustomValidity("El archivo está vacío o excede el tamaño máximo permitido.");
            }
            input.reportValidity();
        });
    });

    window.GamerCompras = { moneda, mensaje, solicitar, actualizarConteo, bloquear };
})();
