// Emitir el total a pagar (ticket): recepcionista o administrador.
async function cargar() {
  const { datos } = await pedir("/api/ventas");
  $("#ventas").innerHTML = tabla([
    { t: "Venta", v: (v) => String(v.id_venta).padStart(6, "0"), clase: "num" },
    { t: "Fecha", v: (v) => escapar(fechaHora(v.fecha_venta)) },
    { t: "Comprador", v: (v) => escapar(v.comprador) },
    { t: "Estatus", v: (v) => escapar(v.estatus) },
    { t: "Total", v: (v) => fmtDinero.format(v.total), clase: "num" },
    { t: "", v: (v) => `<button type="button" class="boton-chico boton-chico--lleno" data-venta="${v.id_venta}">Emitir ticket</button>` },
  ], datos, "No hay ventas registradas.");
}

$("#ventas").addEventListener("click", async (ev) => {
  const b = ev.target.closest("[data-venta]");
  if (!b) return;
  const { status, datos } = await pedir(`/api/ventas/${b.dataset.venta}/ticket`);
  if (status !== 200) { dialogo({ titulo: "Ticket", html: `<p>${escapar(datos.mensaje)}</p>` }); return; }
  dialogo({ titulo: "Ticket", html: htmlTicket(datos.ticket),
    botones: [{ texto: "Imprimir", clase: "boton--secundario", accion: async () => imprimir() }, { texto: "Cerrar" }] });
});

cargar();
