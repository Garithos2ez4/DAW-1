(() => {
    'use strict';
    const form = document.querySelector('[data-ingreso]'); if (!form) return;
    const q = s => form.querySelector(s), select = q('[data-producto]'), detalle = q('[data-detalles]'), cuerpo = q('[data-lineas]');
    const productos = new Map(), lineas = new Map();
    const moneda = n => new Intl.NumberFormat('es-PE', { style: 'currency', currency: 'PEN' }).format(n);
    const mensaje = (texto, ok = false) => { const e = q('[data-mensaje]'); e.textContent = texto; e.className = 'alert ' + (ok ? 'alert-success' : 'alert-danger'); };
    const valido = (cantidad, costo) => Number.isInteger(cantidad) && cantidad >= 1 && cantidad <= 100000 && Number.isFinite(costo) && costo >= 0 && costo <= 999999.99 && Math.abs(costo * 100 - Math.round(costo * 100)) < 0.0001;
    Array.from(select.options).filter(o => o.value).forEach(o => productos.set(Number(o.value), { nombre: o.dataset.nombre, sku: o.dataset.sku }));
    try {
        const guardado = JSON.parse(detalle.value || '[]');
        if (Array.isArray(guardado)) guardado.forEach(x => {
            const id = Number(x.idProducto ?? x.IdProducto), cantidad = Number(x.cantidad ?? x.Cantidad), costo = Number(x.montoUnitario ?? x.MontoUnitario);
            if (productos.has(id) && valido(cantidad, costo)) lineas.set(id, { idProducto: id, cantidad, montoUnitario: costo });
        });
    } catch { mensaje('No se pudo recuperar el detalle anterior.'); }
    function totales() {
        detalle.value = JSON.stringify([...lineas.values()]);
        const centavos = [...lineas.values()].reduce((s, x) => s + x.cantidad * Math.round(x.montoUnitario * 100), 0);
        const igv = q('[data-tipo]').selectedOptions[0]?.dataset.igv === 'true' ? Math.round(centavos * 18 / 100) : 0;
        q('[data-subtotal]').textContent = moneda(centavos / 100); q('[data-total-igv]').textContent = moneda(igv / 100); q('[data-total]').textContent = moneda((centavos + igv) / 100);
    }
    function celda(tr, texto) { const td = tr.insertCell(); td.textContent = texto; return td; }
    function render() {
        cuerpo.replaceChildren();
        if (!lineas.size) { const tr = cuerpo.insertRow(), td = celda(tr, 'Aún no hay productos en el detalle.'); td.colSpan = 5; td.className = 'text-center text-muted'; }
        for (const x of lineas.values()) {
            const tr = cuerpo.insertRow(), p = productos.get(x.idProducto);
            celda(tr, `${p.sku} - ${p.nombre}`);
            const cant = document.createElement('input'), costo = document.createElement('input');
            [[cant, x.cantidad, 1, 100000, 1, 'Cantidad'], [costo, x.montoUnitario, 0, 999999.99, 0.01, 'Costo unitario']].forEach(([el, val, min, max, step, label]) => {
                el.type = 'number'; el.value = val; el.min = min; el.max = max; el.step = step; el.required = true; el.className = 'form-control form-control-sm'; el.setAttribute('aria-label', `${label} de ${p.sku}`); tr.insertCell().append(el);
            });
            const subtotal = celda(tr, moneda(x.cantidad * x.montoUnitario));
            const b = document.createElement('button'); b.type = 'button'; b.className = 'btn btn-sm btn-outline-danger'; b.textContent = 'Quitar'; tr.insertCell().append(b);
            b.addEventListener('click', () => { lineas.delete(x.idProducto); render(); });
            function actualizar() {
                if (!cant.checkValidity() || !costo.checkValidity() || !valido(cant.valueAsNumber, costo.valueAsNumber)) return;
                x.cantidad = cant.valueAsNumber; x.montoUnitario = costo.valueAsNumber; subtotal.textContent = moneda(x.cantidad * x.montoUnitario); totales();
            }
            cant.addEventListener('input', actualizar); costo.addEventListener('input', actualizar);
        }
        totales();
    }
    q('[data-agregar]').addEventListener('click', () => {
        const id = Number(select.value), cantidad = q('[data-cantidad]').valueAsNumber, costo = q('[data-costo]').valueAsNumber;
        if (!productos.has(id) || !valido(cantidad, costo)) { mensaje('Selecciona un producto, una cantidad entera positiva y un costo válido (hasta dos decimales).'); return; }
        if (lineas.has(id)) { mensaje('El producto ya está en el detalle. Edita su cantidad o costo en la tabla.'); return; }
        if (lineas.size >= 100) { mensaje('Máximo 100 productos por ingreso.'); return; }
        lineas.set(id, { idProducto: id, cantidad, montoUnitario: costo }); render(); mensaje('Producto agregado.', true);
        q('[data-cantidad]').value = '1'; q('[data-costo]').value = ''; select.value = '';
    });
    const buscar = q('[data-ejecutar-busqueda]');
    buscar.addEventListener('click', async () => {
        buscar.disabled = true;
        try {
            const url = new URL(form.dataset.buscarUrl, location.origin); url.searchParams.set('texto', q('[data-buscar]').value);
            const res = await fetch(url, { headers: { Accept: 'application/json' } });
            if (!res.ok) throw new Error(); const datos = await res.json();
            select.replaceChildren(new Option('Seleccione', ''));
            datos.forEach(p => { productos.set(p.idProducto, { nombre: p.nombre, sku: p.sku }); select.add(new Option(`${p.sku} - ${p.nombre} (stock: ${p.stockActual})`, p.idProducto)); });
            mensaje(`${datos.length} producto(s) encontrado(s).`, true);
        } catch { mensaje('No fue posible consultar los productos. Verifica tu sesión.'); }
        finally { buscar.disabled = false; }
    });
    q('[data-buscar]').addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); buscar.click(); } });
    q('[data-tipo]').addEventListener('change', totales);
    q('[data-archivo-ingreso]').addEventListener('change', function () {
        this.setCustomValidity(''); const a = this.files[0];
        if (a && (!/\.(pdf|jpe?g|png)$/i.test(a.name) || a.size === 0 || a.size > 5 * 1024 * 1024)) { this.setCustomValidity('Archivo no válido (PDF/JPG/PNG, máximo 5 MB).'); this.reportValidity(); }
    });
    form.addEventListener('submit', e => {
        if (!lineas.size) { e.preventDefault(); mensaje('Agrega al menos un producto.'); return; }
        totales(); q('[data-confirmar]').disabled = true;
    });
    render();
})();
