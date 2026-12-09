// Mi agenda (Doctor): jornada, próximas citas, cancelación, receta, citas atendidas
// y pendientes, e historial de citas de sus pacientes (bitácora).
const panelJornada = $("#panel-jornada");
const panelCitas = $("#panel-citas");
const aviso = $("#aviso");
let citas = [];

async function cargar() {
  try {
    const { datos } = await pedir("/api/mi-agenda");
    const d = datos.doctor;
    panel(panelJornada, "Mi jornada", `
      <dl class="doctor__datos">
        <dt>Especialidad</dt><dd>${escapar(d.especialidad)}</dd>
        <dt>Cédula</dt><dd>${escapar(d.cedula_profesional)}</dd>
        <dt>Consultorio</dt><dd>${escapar(d.consultorio)} (${escapar(d.ubicacion)})</dd>
        <dt>Jornada</dt><dd>Lunes a viernes, ${escapar(d.hora_inicio)} a ${escapar(d.hora_fin)}</dd>
      </dl>`);

    citas = datos.citas;
    if (!citas.length) {
      panel(panelCitas, "Próximas citas", `<p class="vacio">No tienes citas próximas.</p>`);
      return;
    }
    const ahora = new Date();
    panel(panelCitas, "Próximas citas", `<ul class="lista lista--amplia">${citas.map((c, i) => {
      const cancelable = esPendiente(c.estatus) && new Date(c.fecha_hora_inicio) > ahora;
      // la receta solo se habilita el día de la cita
      const receta = c.estatus === "Pagada pendiente por atender" && new Date(c.fecha_hora_inicio).toDateString() === ahora.toDateString();
      return `
      <li>
        <span class="cuando">${escapar(fechaHora(c.fecha_hora_inicio))}</span>
        ${etiquetaEstatus(c.estatus)}
        <span class="detalle">${escapar(c.folio_cita)} — ${escapar(c.paciente)}</span>
        ${receta || cancelable ? `<span class="acciones">
          ${receta ? `<button type="button" class="boton-chico boton-chico--lleno" data-receta="${i}">Generar receta</button>` : ""}
          ${cancelable ? `<button type="button" class="boton-texto" data-i="${i}">Cancelar cita</button>` : ""}</span>` : ""}
      </li>`;
    }).join("")}</ul>`);
  } catch (e) {
    avisoError(aviso, "No se pudo cargar tu agenda", e.message);
  }
}

panelCitas.addEventListener("click", (ev) => {
  const r = ev.target.closest("[data-receta]");
  if (r) { generarReceta(citas[Number(r.dataset.receta)]); return; }
  const b = ev.target.closest("[data-i]");
  if (!b) return;
  const c = citas[Number(b.dataset.i)];
  abrirCancelacion({ ...c, detalle: c.paciente }, aviso, () => { cargar(); cargarSolo(); });
});

// ---------- Generar receta (un renglón por medicamento) ----------
function renglonMed() {
  return `<div class="med" data-med>
    <div><label>Medicamento</label><input type="text" name="nombre_medicamento" maxlength="120"></div>
    <div><label>Dosis</label><input type="text" name="dosis" maxlength="100" placeholder="1 tableta"></div>
    <div><label>Frecuencia</label><input type="text" name="frecuencia" maxlength="100" placeholder="Cada 8 horas"></div>
    <div><label>Duración</label><input type="text" name="duracion" maxlength="100" placeholder="5 días"></div>
    <div><label>Indicaciones</label><input type="text" name="indicaciones" maxlength="500"></div>
    <div><button type="button" class="boton-chico boton-chico--peligro" data-quitar>Quitar</button></div>
  </div>`;
}

function generarReceta(c) {
  dialogo({
    titulo: `Receta de la cita ${c.folio_cita}`,
    html: `<p class="dialogo__cita">${escapar(c.paciente)} — ${escapar(fechaHora(c.fecha_hora_inicio))}</p>
      <label for="rc-diag">Diagnóstico</label><textarea id="rc-diag" rows="2" maxlength="1000"></textarea>
      <h3 style="margin:14px 0 0;font-size:1rem">Medicamentos y tratamiento</h3>
      <div id="rc-meds">${renglonMed()}</div>
      <button type="button" class="boton-chico" id="rc-agregar" style="margin:10px 0 0">+ Agregar medicamento</button>
      <label for="rc-obs">Observaciones</label><textarea id="rc-obs" rows="2" maxlength="1000"></textarea>`,
    alAbrir: (cuerpo) => {
      cuerpo.querySelector("#rc-agregar").onclick = () => cuerpo.querySelector("#rc-meds").insertAdjacentHTML("beforeend", renglonMed());
      cuerpo.querySelector("#rc-meds").onclick = (ev) => { if (ev.target.closest("[data-quitar]")) ev.target.closest("[data-med]").remove(); };
    },
    botones: [
      { texto: "Volver", clase: "boton--secundario" },
      { texto: "Guardar receta", accion: async (cerrar, error) => {
        const medicamentos = [...document.querySelectorAll("#rc-meds [data-med]")].map((fila) => {
          const m = {};
          fila.querySelectorAll("input").forEach((inp) => { m[inp.name] = inp.value.trim(); });
          return m;
        }).filter((m) => Object.values(m).some((v) => v));
        if (!$("#rc-diag").value.trim()) { error("Escribe el diagnóstico."); return; }
        const { status, datos } = await enviar(`/api/citas/${encodeURIComponent(c.folio_cita)}/receta`, {
          diagnostico: $("#rc-diag").value, observaciones: $("#rc-obs").value, medicamentos });
        if (status !== 200 || !datos.ok) { error(datos.mensaje || "No se pudo guardar la receta."); return; }
        cerrar();
        avisoOk(aviso, `Receta ${datos.receta.folio_receta} generada`, `La cita ${c.folio_cita} quedó como «Atendida».`);
        cargar(); cargarSolo();
        dialogo({ titulo: `Receta ${datos.receta.folio_receta}`, html: htmlReceta(datos.receta),
          botones: [{ texto: "Imprimir", clase: "boton--secundario", accion: async () => imprimir() }, { texto: "Cerrar" }] });
      } },
    ],
  });
}

// ---------- Solo citas atendidas y pendientes por atender (vista vw_AgendaDoctor) ----------
async function cargarSolo() {
  const { datos } = await pedir("/api/citas-del-medico");
  $("#solo-tabla").innerHTML = tabla([
    { t: "Folio", v: (c) => escapar(c.folio_cita) },
    { t: "Fecha y hora", v: (c) => escapar(fechaHora(c.fecha_hora_inicio)) },
    { t: "Paciente", v: (c) => escapar(c.paciente) },
    { t: "Estatus", v: (c) => etiquetaEstatus(c.estatus) },
  ], datos, "No tienes citas atendidas ni pendientes por atender.");
}

// ---------- Historial de citas de sus pacientes (bitácora) ----------
async function cargarPacientes() {
  const { datos } = await pedir("/api/mis-pacientes");
  $("#bit-paciente").innerHTML = `<option value="">Selecciona un paciente</option>` +
    datos.map((p) => `<option value="${p.id_paciente}">${escapar(p.nombre)} (id ${p.id_paciente})</option>`).join("");
}
$("#bit-paciente").addEventListener("change", async (ev) => {
  if (!ev.target.value) { $("#bit-tabla").innerHTML = ""; return; }
  const { status, datos } = await pedir(`/api/pacientes/${ev.target.value}/bitacora`);
  if (status !== 200) { $("#bit-tabla").innerHTML = `<p class="vacio">${escapar(datos.mensaje)}</p>`; return; }
  $("#bit-tabla").innerHTML = tabla([
    { t: "Id", v: (b) => b.id_bitacora, clase: "num" },
    { t: "Movimiento", v: (b) => escapar(fechaHora(b.fecha_movimiento)) },
    { t: "Folio", v: (b) => escapar(b.folio_cita) },
    { t: "Fecha de la cita", v: (b) => escapar(fechaHora(b.fecha_cita)) },
    { t: "Estatus", v: (b) => etiquetaEstatus(b.estatus_cita) },
    { t: "Doctor", v: (b) => `${escapar(b.nombre_doctor)}<span class="sub">${escapar(b.especialidad)}</span>` },
    { t: "Costo", v: (b) => fmtDinero.format(b.costo), clase: "num" },
    { t: "Paciente", v: (b) => escapar(b.nombre_paciente) },
    { t: "Diagnóstico", v: (b) => escapar(b.diagnostico || "—") },
  ], datos, "Sin movimientos.");
});


cargar();
cargarSolo();
cargarPacientes();
