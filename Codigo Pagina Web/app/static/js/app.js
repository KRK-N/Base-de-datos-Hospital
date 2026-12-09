// Agendar cita (Paciente y Recepcionista): catálogos, contexto del doctor/paciente, envío y cancelación.
const ES_PACIENTE = window.SESION.rol === "Paciente";

const el = {
  form: $("#form-cita"),
  paciente: $("#paciente"),
  especialidad: $("#especialidad"),
  doctor: $("#doctor"),
  fecha: $("#fecha"),
  hora: $("#hora"),
  boton: $("#btn-agendar"),
  resultado: $("#resultado"),
  panelDoctor: $("#panel-doctor"),
  panelHorarios: $("#panel-horarios"),
  panelAgenda: $("#panel-agenda"),
  panelPendientes: $("#panel-pendientes"),
  panelMisCitas: $("#panel-mis-citas"),
};

let doctores = [];
let especialidades = [];
let misCitas = [];

function opciones(select, items, valor, texto, vacio) {
  select.innerHTML = `<option value="">${escapar(vacio)}</option>` +
    items.map((i) => `<option value="${escapar(String(valor(i)))}">${escapar(texto(i))}</option>`).join("");
}

// ---------- catálogos ----------
async function cargarCatalogos() {
  try {
    const esp = await pedir("/api/especialidades");
    especialidades = esp.datos;
    opciones(el.especialidad, especialidades, (e) => e.id_especialidad,
      (e) => `${e.nombre} — ${fmtDinero.format(e.costo_consulta)}`, "Selecciona una especialidad");
    if (!ES_PACIENTE) {
      const pac = await pedir("/api/pacientes");
      opciones(el.paciente, pac.datos, (p) => p.id_paciente, (p) => p.nombre, "Selecciona un paciente");
    }
  } catch (e) {
    avisoError(el.resultado, "No se pudo conectar con la base de datos",
      "Revisa que SQL Server esté encendido y que los datos de config.py sean correctos.");
  }
}

function llenarHoras() {
  const horas = [];
  for (let h = 6; h <= 23; h++) horas.push(`${String(h).padStart(2, "0")}:00`);
  el.hora.innerHTML = `<option value="">--:--</option>` + horas.map((h) => `<option>${h}</option>`).join("");
}

// ---------- doctor ----------
el.especialidad.addEventListener("change", async () => {
  limpiarDoctor();
  const id = el.especialidad.value;
  if (!id) {
    el.doctor.disabled = true;
    opciones(el.doctor, [], null, null, "Primero elige la especialidad");
    return;
  }
  const { datos } = await pedir(`/api/doctores?especialidad=${encodeURIComponent(id)}`);
  doctores = datos;
  el.doctor.disabled = false;
  opciones(el.doctor, doctores, (d) => d.cedula_profesional,
    (d) => `${d.nombre} (${d.hora_inicio}–${d.hora_fin})`, "Selecciona un doctor");
});

el.doctor.addEventListener("change", () => {
  const d = doctores.find((x) => x.cedula_profesional === el.doctor.value);
  if (!d) { limpiarDoctor(); return; }
  const esp = especialidades.find((e) => String(e.id_especialidad) === el.especialidad.value);
  panel(el.panelDoctor, "Doctor", `
    <p class="doctor__nombre">${escapar(d.nombre)}</p>
    <dl class="doctor__datos">
      <dt>Especialidad</dt><dd>${escapar(esp ? esp.nombre : "")}</dd>
      <dt>Cédula</dt><dd>${escapar(d.cedula_profesional)}</dd>
      <dt>Consultorio</dt><dd>${escapar(d.consultorio)}</dd>
      <dt>Jornada</dt><dd>Lunes a viernes, ${escapar(d.hora_inicio)} a ${escapar(d.hora_fin)}</dd>
    </dl>`);
  cargarAgenda();
  cargarHorarios();
});

function limpiarDoctor() {
  panel(el.panelDoctor, "Doctor", `<p class="vacio">Elige una especialidad y un doctor para ver su jornada.</p>`);
  panel(el.panelHorarios, "Horarios libres", `<p class="vacio">Elige doctor y fecha para ver las horas disponibles.</p>`);
  panel(el.panelAgenda, "Agenda del doctor", `<p class="vacio">Sin doctor seleccionado.</p>`);
}

async function cargarAgenda() {
  const ced = el.doctor.value;
  if (!ced) return;
  const { datos } = await pedir(`/api/agenda?cedula=${encodeURIComponent(ced)}`);
  if (!datos.length) {
    panel(el.panelAgenda, "Agenda del doctor", `<p class="vacio">No tiene citas próximas.</p>`);
    return;
  }
  // Un paciente ve los horarios ocupados, pero no los nombres de otros pacientes
  panel(el.panelAgenda, "Agenda del doctor", `<ul class="lista">${datos.map((c) => `
    <li>
      <span class="cuando">${escapar(fechaHora(c.fecha_hora_inicio))}</span>
      ${etiquetaEstatus(ES_PACIENTE ? "Ocupado" : c.estatus)}
      ${ES_PACIENTE ? "" : `<span class="detalle">${escapar(c.folio_cita)} — ${escapar(c.paciente)}</span>`}
    </li>`).join("")}</ul>`);
}

async function cargarHorarios() {
  const ced = el.doctor.value, fecha = el.fecha.value;
  if (!ced || !fecha) return;
  const { datos } = await pedir(`/api/disponibles?cedula=${encodeURIComponent(ced)}&fecha=${encodeURIComponent(fecha)}`);
  if (!datos.length) {
    panel(el.panelHorarios, "Horarios libres",
      `<p class="vacio">No hay horas disponibles ese día. Puede ser fin de semana, día festivo, estar fuera del rango de 48 horas a 3 meses o tener la agenda llena.</p>`);
    return;
  }
  panel(el.panelHorarios, "Horarios libres", `<div class="horarios">${datos.map((h) =>
    `<button type="button" class="horario" data-hora="${h}" aria-pressed="${el.hora.value === h}">${h}</button>`).join("")}</div>`);
}

el.panelHorarios.addEventListener("click", (ev) => {
  const b = ev.target.closest(".horario");
  if (!b) return;
  el.hora.value = b.dataset.hora;
  el.panelHorarios.querySelectorAll(".horario").forEach((x) => x.setAttribute("aria-pressed", x === b));
});

el.fecha.addEventListener("change", cargarHorarios);

// ---------- citas del paciente ----------
async function cargarPendientes() {
  if (!el.panelPendientes) return;
  const id = el.paciente.value;
  if (!id) {
    panel(el.panelPendientes, "Citas pendientes del paciente", `<p class="vacio">Sin paciente seleccionado.</p>`);
    return;
  }
  const { datos } = await pedir(`/api/pendientes?paciente=${encodeURIComponent(id)}`);
  if (!datos.length) {
    panel(el.panelPendientes, "Citas pendientes del paciente", `<p class="vacio">No tiene citas por atender.</p>`);
    return;
  }
  panel(el.panelPendientes, "Citas pendientes del paciente", `<ul class="lista">${datos.map((c) => `
    <li>
      <span class="cuando">${escapar(fechaHora(c.fecha_hora_inicio))}</span>
      ${etiquetaEstatus(c.estatus)}
      <span class="detalle">${escapar(c.folio_cita)} — ${escapar(c.especialidad)}, ${escapar(c.doctor)}</span>
    </li>`).join("")}</ul>`);
}

async function cargarMisCitas() {
  if (!el.panelMisCitas) return;
  const { datos } = await pedir("/api/mis-citas");
  misCitas = datos;
  if (!datos.length) {
    panel(el.panelMisCitas, "Mis citas", `<p class="vacio">Todavía no tienes citas. Agenda la primera con el formulario.</p>`);
    return;
  }
  const ahora = new Date();
  panel(el.panelMisCitas, "Mis citas", `<ul class="lista">${datos.map((c, i) => {
    const cancelable = esPendiente(c.estatus) && new Date(c.fecha_hora_inicio) > ahora;
    const pagable = c.estatus === "Agendada pendiente de pago" && new Date(c.fecha_limite_pago) > ahora;
    return `
    <li>
      <span class="cuando">${escapar(fechaHora(c.fecha_hora_inicio))}</span>
      ${etiquetaEstatus(c.estatus)}
      <span class="detalle">${escapar(c.folio_cita)} — ${escapar(c.especialidad)}, ${escapar(c.doctor)}${pagable ? ` · Pagar antes de ${escapar(fechaHora(c.fecha_limite_pago))}` : ""}</span>
      ${pagable || cancelable ? `<span class="acciones">
        ${pagable ? `<button type="button" class="boton-chico boton-chico--lleno" data-pagar="${i}">Pagar</button>` : ""}
        ${cancelable ? `<button type="button" class="boton-texto" data-i="${i}">Cancelar cita</button>` : ""}</span>` : ""}
    </li>`;
  }).join("")}</ul>`);
}

if (el.panelMisCitas) {
  el.panelMisCitas.addEventListener("click", (ev) => {
    const pago = ev.target.closest("[data-pagar]");
    if (pago) { pagarCita(misCitas[Number(pago.dataset.pagar)]); return; }
    const b = ev.target.closest("[data-i]");
    if (!b) return;
    const c = misCitas[Number(b.dataset.i)];
    abrirCancelacion({ ...c, detalle: `${c.especialidad}, ${c.doctor}` }, el.resultado, () => {
      cargarMisCitas(); cargarAgenda(); cargarHorarios();
    });
  });
}

function refrescarPaciente() {
  ES_PACIENTE ? cargarMisCitas() : cargarPendientes();
}
if (!ES_PACIENTE) el.paciente.addEventListener("change", cargarPendientes);

// ---------- resultado ----------
function mostrarComprobante(c) {
  const fecha = fmtFecha.format(new Date(`${c.fecha}T00:00:00`));
  el.resultado.innerHTML = `
    <article class="talon" aria-label="Comprobante de cita">
      <div class="talon__cabeza">
        <div>
          <p class="talon__estado">Cita agendada</p>
          <p class="talon__folio">${escapar(c.folio_cita)}</p>
        </div>
        <div class="talon__costo"><span>Costo de la consulta</span><strong>${fmtDinero.format(c.costo)}</strong></div>
      </div>
      <div class="talon__corte" aria-hidden="true"></div>
      <dl class="talon__datos">
        <div><dt>Paciente</dt><dd>${escapar(c.nombre_paciente)}</dd></div>
        <div><dt>Doctor</dt><dd>${escapar(c.doctor)}</dd></div>
        <div><dt>Fecha</dt><dd>${escapar(fecha)}</dd></div>
        <div><dt>Horario</dt><dd>${escapar(c.horario)}</dd></div>
        <div><dt>Especialidad</dt><dd>${escapar(c.especialidad)}</dd></div>
        <div><dt>Consultorio</dt><dd>${escapar(c.consultorio)} (${escapar(c.ubicacion)})</dd></div>
        <div><dt>Línea de pago</dt><dd>${escapar(c.linea_pago)}</dd></div>
        <div><dt>Pagar antes de</dt><dd>${escapar(fechaHora(c.fecha_limite_pago))}</dd></div>
      </dl>
      <div class="talon__leyendas">
        <p>${escapar(c.leyenda_pago)}</p>
        <p>${escapar(c.leyenda_cancelacion)}</p>
      </div>
    </article>`;
  el.resultado.scrollIntoView({ behavior: "smooth", block: "start" });
}

// ---------- envío ----------
el.form.addEventListener("submit", async (ev) => {
  ev.preventDefault();
  const campos = [el.paciente, el.doctor, el.fecha, el.hora];
  campos.forEach((c) => c.classList.remove("campo-error"));
  const vacios = campos.filter((c) => !c.value);
  if (vacios.length) {
    vacios.forEach((c) => c.classList.add("campo-error"));
    avisoError(el.resultado, "Faltan datos",
      ES_PACIENTE ? "Completa doctor, fecha y hora para agendar la cita." : "Completa paciente, doctor, fecha y hora para agendar la cita.");
    if (vacios[0].type !== "hidden") vacios[0].focus();
    return;
  }

  el.boton.disabled = true;
  el.boton.textContent = "Agendando…";
  try {
    const { status, datos } = await pedir("/api/citas", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        id_paciente: el.paciente.value,
        cedula_profesional: el.doctor.value,
        fecha: el.fecha.value,
        hora: el.hora.value,
      }),
    });
    if (status === 201 && datos.ok) {
      mostrarComprobante(datos.comprobante);
      cargarAgenda(); cargarHorarios(); refrescarPaciente();
    } else {
      avisoError(el.resultado, datos.regla || "No se pudo agendar la cita", datos.mensaje, datos.codigo);
    }
  } catch (e) {
    avisoError(el.resultado, "No se pudo agendar la cita", e.message);
  } finally {
    el.boton.disabled = false;
    el.boton.textContent = "Agendar cita";
  }
});

llenarHoras();
cargarCatalogos();
if (ES_PACIENTE) cargarMisCitas();

// ---------- Actualizar estatus: pagar la cita (pendiente de pago -> pendiente por atender) ----------
function pagarCita(c) {
  dialogo({
    titulo: `Pagar cita ${c.folio_cita}`,
    html: `<p class="dialogo__cita">${escapar(fechaHora(c.fecha_hora_inicio))} — ${escapar(c.especialidad)}, ${escapar(c.doctor)}</p>
      <p>Monto: <strong>${fmtDinero.format(c.costo)}</strong>. Tienes hasta el ${escapar(fechaHora(c.fecha_limite_pago))}.</p>
      <label for="dg-metodo">Método de pago</label>
      <select id="dg-metodo"><option>Tarjeta</option><option>Transferencia</option></select>`,
    botones: [
      { texto: "Volver", clase: "boton--secundario" },
      { texto: "Pagar", accion: async (cerrar, error) => {
        const { status, datos } = await enviar(`/api/citas/${encodeURIComponent(c.folio_cita)}/pagar`, { metodo_pago: $("#dg-metodo").value });
        if (status !== 200 || !datos.ok) { error(datos.mensaje || "No se pudo registrar el pago."); return; }
        cerrar();
        avisoOk(el.resultado, `Cita ${c.folio_cita} pagada`, `Referencia ${datos.pago.referencia_pago}. Tu cita quedó como «Pagada pendiente por atender».`);
        cargarMisCitas();
      } },
    ],
  });
}

