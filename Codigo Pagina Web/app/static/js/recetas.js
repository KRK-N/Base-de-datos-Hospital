// Mostrar todas las recetas emitidas por el médico (vistas vw_RecetaMedica y vw_RecetaMedicamentos).
let recetas = [];

async function cargar() {
  const { datos } = await pedir("/api/recetas");
  recetas = datos;
  $("#recetas").innerHTML = tabla([
    { t: "Num. receta", v: (r) => `<strong>${escapar(r.num_receta)}</strong>` },
    { t: "Fecha", v: (r) => escapar(fechaHora(r.fecha)) },
    { t: "Paciente", v: (r) => escapar(r.nombre_paciente) },
    { t: "Médico", v: (r) => escapar(r.nombre_doctor) },
    { t: "Diagnóstico", v: (r) => escapar(r.diagnostico) },
    { t: "Medicamentos y tratamiento", v: (r) => r.medicamentos.map((m) =>
        `<strong>${escapar(m.medicamento)}</strong><span class="sub">${escapar(m.tratamiento)}${m.duracion ? `, ${escapar(m.duracion)}` : ""}</span>`).join("") || "—" },
    { t: "Observaciones", v: (r) => escapar(r.observaciones) },
    { t: "", v: (r, i) => `<button type="button" class="boton-chico" data-i="${i}">Ver receta</button>` },
  ], recetas, "Todavía no has emitido recetas.");
}

$("#recetas").addEventListener("click", async (ev) => {
  const b = ev.target.closest("[data-i]");
  if (!b) return;
  const { datos } = await pedir(`/api/recetas/${encodeURIComponent(recetas[Number(b.dataset.i)].num_receta)}`);
  dialogo({ titulo: `Receta ${datos.receta.folio_receta}`, html: htmlReceta(datos.receta),
    botones: [{ texto: "Imprimir", clase: "boton--secundario", accion: async () => imprimir() }, { texto: "Cerrar" }] });
});

cargar();
