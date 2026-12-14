$(function () {
    function mensaje(elemento, texto, ok) {
        $(elemento).text(texto).removeClass('d-none alert-success alert-danger').addClass(ok ? 'alert-success' : 'alert-danger');
    }
    $('[data-gestion-tabla]').on('click', '[data-eliminar-producto]', function () {
        if (!window.confirm('¿Eliminar definitivamente este producto? Si tiene movimientos, desactívelo.')) return;
        const boton = $(this), tabla = boton.closest('[data-gestion-tabla]');
        boton.prop('disabled', true);
        $.ajax({ url: tabla.data('url-eliminar'), method: 'POST', dataType: 'json',
            data: { id: boton.data('id') }, headers: { RequestVerificationToken: tabla.find('[name="__RequestVerificationToken"]').val() }
        }).done(function (r) {
            mensaje('#alertaEstado', r.mensaje, r.ok);
            if (r.ok) { boton.closest('tr').remove(); tabla.find('[data-total-productos]').text('Productos (' + tabla.find('tbody tr').length + ')'); }
        }).fail(() => mensaje('#alertaEstado', 'No se pudo eliminar. Verifica tu sesión.', false))
          .always(() => boton.prop('disabled', false));
    });
    $('[data-inventario]').on('click', '[data-guardar-inventario]', function () {
        const boton = $(this), fila = boton.closest('tr'), tabla = boton.closest('[data-inventario]');
        const minimo = fila.find('[data-minimo]')[0], ubicacion = fila.find('[data-ubicacion]')[0];
        if (!minimo.reportValidity() || !ubicacion.reportValidity()) return;
        boton.prop('disabled', true);
        $.ajax({ url: tabla.data('url'), method: 'POST', dataType: 'json',
            data: { idInventario: fila.data('id'), stockMinimo: minimo.value, ubicacion: ubicacion.value },
            headers: { RequestVerificationToken: tabla.find('[name="__RequestVerificationToken"]').val() }
        }).done(function (r) {
            mensaje('#mensajeInventario', r.mensaje, r.ok);
            if (r.ok) {
                const stock = Number(fila.data('stock')), bajo = stock <= Number(minimo.value);
                fila.find('[data-estado-stock]').text(stock === 0 ? 'AGOTADO' : bajo ? 'BAJO' : 'NORMAL')
                    .removeClass('bg-danger bg-warning text-dark bg-success').addClass(stock === 0 ? 'bg-danger' : bajo ? 'bg-warning text-dark' : 'bg-success');
            }
        }).fail(() => mensaje('#mensajeInventario', 'No se pudo guardar. Verifica tu sesión.', false))
          .always(() => boton.prop('disabled', false));
    });
    $('[data-imagen-producto]').on('change', function () {
        const input = this, imagen = document.querySelector('[data-preview-producto]');
        if (imagen.dataset.url) URL.revokeObjectURL(imagen.dataset.url);
        imagen.hidden = true; input.setCustomValidity('');
        const archivo = input.files[0]; if (!archivo) return;
        if (!/\.(jpe?g|png|webp)$/i.test(archivo.name) || archivo.size === 0 || archivo.size > 5 * 1024 * 1024) {
            input.setCustomValidity('Selecciona una imagen JPG, PNG o WEBP de hasta 5 MB.'); input.reportValidity(); return;
        }
        imagen.dataset.url = URL.createObjectURL(archivo); imagen.src = imagen.dataset.url; imagen.hidden = false;
    });
});
