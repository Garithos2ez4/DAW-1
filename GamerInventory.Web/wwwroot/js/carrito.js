(() => {
    "use strict";
    const raiz = document.querySelector("[data-compras-carrito]");
    if (!raiz) return;
    const formulario = raiz.querySelector("[data-compras-confirmar]");
    if (!formulario) return; // El carrito se cargó vacío.
    const compras = window.GamerCompras;
    const token = formulario.querySelector('input[name="__RequestVerificationToken"]').value;
    const tipo = formulario.querySelector("[data-compras-tipo]");
    const contenido = raiz.querySelector("[data-compras-contenido]");
    let subtotal = Number(raiz.dataset.subtotal);
    let ocupado = false;
    let enviando = false;
    const cantidades = new Map();
    const filas = () => [...raiz.querySelectorAll("[data-compras-fila]")];
    filas().forEach(fila => cantidades.set(fila.dataset.productoId, fila.querySelector("[data-compras-cantidad]").valueAsNumber));

    function actualizarTotales() {
        // Se trabaja en céntimos para evitar errores de punto flotante en el IGV estimado.
        const centimos = Math.round(subtotal * 100);
        const igv = tipo.selectedOptions[0]?.dataset.igv === "1" ? Math.round(centimos * 18 / 100) : 0;
        raiz.querySelector("[data-compras-subtotal]").textContent = compras.moneda(centimos / 100);
        raiz.querySelector("[data-compras-igv]").textContent = compras.moneda(igv / 100);
        raiz.querySelector("[data-compras-total]").textContent = compras.moneda((centimos + igv) / 100);
    }

    function aplicarRespuesta(respuesta) {
        subtotal = Number(respuesta.subTotal);
        compras.actualizarConteo(raiz, respuesta.totalItems);
        actualizarTotales();
        if (filas().length === 0) {
            contenido.hidden = true;
            raiz.querySelector("[data-compras-vacio]").hidden = false;
        }
    }

    async function ejecutar(url, datos, alCompletar, alFallar) {
        if (ocupado || enviando) return;
        ocupado = true;
        const desbloquear = compras.bloquear(raiz, "[data-compras-cantidad], [data-compras-actualizar], [data-compras-eliminar], [data-compras-vaciar], [data-compras-finalizar]");
        try {
            const respuesta = await compras.solicitar(url, { ...datos, __RequestVerificationToken: token });
            if (!respuesta.ok) {
                compras.mensaje(raiz, respuesta.mensaje || "No se pudo actualizar el carrito.", false);
                if (alFallar) alFallar();
                return;
            }
            alCompletar(respuesta);
            aplicarRespuesta(respuesta);
        } catch (error) {
            compras.mensaje(raiz, error.message, false);
            if (alFallar) alFallar();
        } finally {
            desbloquear();
            ocupado = false;
        }
    }

    function actualizarCantidad(fila) {
        const idProducto = fila.dataset.productoId;
        const input = fila.querySelector("[data-compras-cantidad]");
        if (!input.reportValidity() || !Number.isInteger(input.valueAsNumber) || input.valueAsNumber < 1 || input.valueAsNumber > 2147483647) {
            compras.mensaje(raiz, "Ingresa una cantidad entera mayor a cero.", false);
            input.value = cantidades.get(idProducto);
            return;
        }
        const cantidad = input.valueAsNumber;
        if (cantidad === cantidades.get(idProducto)) return;
        ejecutar(raiz.dataset.actualizarUrl, { idProducto, cantidad }, respuesta => {
            if (respuesta.eliminado) {
                cantidades.delete(idProducto);
                fila.remove();
            } else {
                cantidades.set(idProducto, cantidad);
                input.value = cantidad;
                fila.querySelector("[data-compras-item-subtotal]").textContent = compras.moneda(respuesta.itemSubTotal);
                if (Number.isInteger(respuesta.stockDisponible)) fila.querySelector("[data-compras-stock]").textContent = respuesta.stockDisponible;
            }
            compras.mensaje(raiz, "Cantidad actualizada.", true);
        }, () => { input.value = cantidades.get(idProducto); });
    }

    filas().forEach(fila => {
        const input = fila.querySelector("[data-compras-cantidad]");
        fila.querySelector("[data-compras-actualizar]").addEventListener("click", () => actualizarCantidad(fila));
        input.addEventListener("keydown", evento => {
            if (evento.key === "Enter") { evento.preventDefault(); actualizarCantidad(fila); }
        });
        fila.querySelector("[data-compras-eliminar]").addEventListener("click", () => {
            ejecutar(raiz.dataset.eliminarUrl, { idProducto: fila.dataset.productoId }, () => {
                cantidades.delete(fila.dataset.productoId);
                fila.remove();
                compras.mensaje(raiz, "Producto retirado del carrito.", true);
            });
        });
    });
    raiz.querySelector("[data-compras-vaciar]").addEventListener("click", () => {
        if (!window.confirm("¿Deseas retirar todos los productos del carrito?")) return;
        ejecutar(raiz.dataset.vaciarUrl, {}, () => {
            filas().forEach(fila => fila.remove());
            cantidades.clear();
            compras.mensaje(raiz, "Carrito vaciado.", true);
        });
    });
    tipo.addEventListener("change", actualizarTotales);
    formulario.addEventListener("submit", evento => {
        if (ocupado || enviando || filas().length === 0) { evento.preventDefault(); return; }
        // No confirmar cantidades distintas de las que ya están guardadas en sesión.
        const pendiente = filas().find(fila => fila.querySelector("[data-compras-cantidad]").valueAsNumber !== cantidades.get(fila.dataset.productoId));
        if (pendiente) {
            evento.preventDefault();
            compras.mensaje(raiz, "Actualiza las cantidades modificadas antes de confirmar la compra.", false);
            pendiente.querySelector("[data-compras-cantidad]").focus();
            return;
        }
        if (!window.confirm("¿Confirmas la compra y el descuento de existencias?")) { evento.preventDefault(); return; }
        enviando = true;
        const boton = formulario.querySelector("[data-compras-finalizar]");
        boton.disabled = true;
        boton.textContent = "Registrando compra…";
    });
    window.addEventListener("pageshow", evento => { if (evento.persisted) window.location.reload(); });
    actualizarTotales();
})();
