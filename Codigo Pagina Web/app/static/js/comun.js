// Utilidades compartidas por todas las pantallas.
const $ = (sel) => document.querySelector(sel);

const fmtFecha = new Intl.DateTimeFormat("es-MX", { weekday: "short", day: "numeric", month: "short", year: "numeric" });
const fmtHora = new Intl.DateTimeFormat("es-MX", { hour: "2-digit", minute: "2-digit", hour12: false });
const fmtDinero = new Intl.NumberFormat("es-MX", { style: "currency", currency: "MXN" });

function escapar(texto) {
  const d = document.createElement("div");
  d.textContent = texto ?? "";
  return d.innerHTML;
}

function fechaHora(iso) {
  const f = new Date(iso);
  return `${fmtFecha.format(f)}, ${fmtHora.format(f)}`;
}

async function pedir(url, opciones) {
  const resp = await fetch(url, opciones);
  let datos = null;
  try { datos = await resp.json(); } catch { /* respuesta sin JSON */ }
  if (resp.status === 401 && !url.endsWith("/api/login")) {
    window.location.href = "/login";            // la sesión expiró
    throw new Error("Sesión terminada.");
  }
  if (!resp.ok && !datos) throw new Error(`El servidor respondió ${resp.status}.`);
  return { status: resp.status, datos };
}

function panel(nodo, titulo, html) {
  nodo.innerHTML = `<h2>${escapar(titulo)}</h2>${html}`;
}

function esPendiente(estatus) {
  return estatus === "Agendada pendiente de pago" || estatus === "Pagada pendiente por atender";
}

function etiquetaEstatus(estatus) {
  const clase = estatus.startsWith("Pagada") || estatus === "Atendida" ? "etiqueta--pagada"
    : estatus.startsWith("Cancelada") || estatus.startsWith("No acud") ? "etiqueta--gris" : "";
  return `<span class="etiqueta ${clase}">${escapar(estatus)}</span>`;
}

function avisoOk(nodo, titulo, texto) {
  nodo.innerHTML = `<div class="aviso-ok" role="status"><h3>${escapar(titulo)}</h3><p>${escapar(texto)}</p></div>`;
  nodo.scrollIntoView({ behavior: "smooth", block: "start" });
}

function avisoError(nodo, titulo, mensaje, codigo) {
  nodo.innerHTML = `
    <div class="rechazo" role="alert">
      <h3>${escapar(titulo)}</h3>
      <p>${escapar(mensaje)}</p>
      ${codigo ? `<p class="codigo">Código de validación ${escapar(String(codigo))}</p>` : ""}
    </div>`;
  nodo.scrollIntoView({ behavior: "smooth", block: "start" });
}

// ---------- diálogo para cancelar una cita (paciente o doctor) ----------
const POLITICA = {
  Paciente: "Si la cita ya está pagada, se devuelve el 100% al cancelar con 48 horas o más de anticipación, el 50% con 24 horas o más y nada con menos de 24 horas.",
  Doctor: "Cuando el doctor cancela, al paciente se le devuelve el 100% si la cita ya estaba pagada.",
};

function abrirCancelacion(cita, nodoAviso, alTerminar) {
  const dlg = $("#dlg-cancelar");
  $("#dlg-cita").textContent = `${cita.folio_cita} — ${fechaHora(cita.fecha_hora_inicio)}${cita.detalle ? ` — ${cita.detalle}` : ""}`;
  $("#dlg-politica").textContent = POLITICA[window.SESION.rol] || "";
  $("#dlg-motivo").value = "";
  $("#dlg-error").textContent = "";
  $("#dlg-confirmar").disabled = false;

  $("#dlg-volver").onclick = () => dlg.close();
  $("#form-cancelar").onsubmit = async (ev) => {
    ev.preventDefault();
    $("#dlg-confirmar").disabled = true;
    $("#dlg-error").textContent = "";
    try {
      const { status, datos } = await pedir(`/api/citas/${encodeURIComponent(cita.folio_cita)}/cancelar`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ motivo: $("#dlg-motivo").value }),
      });
      if (status === 200 && datos.ok) {
        dlg.close();
        const c = datos.cancelacion;
        const devolucion = c.estaba_pagada
          ? `Devolución del ${Math.round(c.porcentaje)}%: ${fmtDinero.format(c.monto_devuelto)}.`
          : "La cita no estaba pagada, así que no hay devolución.";
        avisoOk(nodoAviso, `Cita ${c.folio_cita} cancelada`, `Quedó como «${c.estatus}». ${devolucion}`);
        alTerminar && alTerminar();
      } else {
        $("#dlg-error").textContent = datos.mensaje || "No se pudo cancelar la cita.";
        $("#dlg-confirmar").disabled = false;
      }
    } catch (e) {
      $("#dlg-error").textContent = e.message;
      $("#dlg-confirmar").disabled = false;
    }
  };
  dlg.showModal();
}

// ---------- diálogo general (receta, ticket, pago) ----------
// botones: [{ texto, clase, accion: async (cerrar, error) => {} }]; sin accion solo cierra.
function dialogo({ titulo, html, botones, alAbrir }) {
  const dlg = $("#dlg-general");
  $("#dg-titulo").textContent = titulo;
  $("#dg-cuerpo").innerHTML = html;
  $("#dg-error").textContent = "";
  const cont = $("#dg-botones");
  cont.innerHTML = "";
  const cerrar = () => dlg.close();
  const error = (msg) => { $("#dg-error").textContent = msg || ""; };
  (botones || [{ texto: "Cerrar", clase: "boton--secundario" }]).forEach((b) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = `boton ${b.clase || ""}`;
    btn.textContent = b.texto;
    btn.onclick = async () => {
      if (!b.accion) { cerrar(); return; }
      error("");
      btn.disabled = true;
      try { await b.accion(cerrar, error); } catch (e) { error(e.message); } finally { btn.disabled = false; }
    };
    cont.appendChild(btn);
  });
  $("#form-general").onsubmit = (ev) => ev.preventDefault();
  dlg.showModal();
  if (alAbrir) alAbrir($("#dg-cuerpo"));
}

async function enviar(url, cuerpo) {
  return pedir(url, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(cuerpo || {}) });
}

function tabla(columnas, filas, vacio) {
  if (!filas.length) return `<p class="vacio">${escapar(vacio || "No hay registros.")}</p>`;
  return `<div class="tabla-marco"><table class="tabla">
    <thead><tr>${columnas.map((c) => `<th>${escapar(c.t)}</th>`).join("")}</tr></thead>
    <tbody>${filas.map((f, i) => `<tr>${columnas.map((c) => `<td class="${c.clase || ""}">${c.v(f, i) ?? ""}</td>`).join("")}</tr>`).join("")}</tbody>
  </table></div>`;
}

function soloFecha(iso) { return iso ? fmtFecha.format(new Date(/^\d{4}-\d{2}-\d{2}$/.test(iso) ? `${iso}T00:00:00` : iso)) : ""; }

// Receta: num, fecha, paciente, edad, médico, cédula, diagnóstico, medicamentos, tratamiento, duración y observaciones
function htmlReceta(r) {
  return `
    <article class="documento">
      <div class="documento__cabeza">
        <div><h3>Receta médica</h3><p>${escapar(r.especialidad)}</p></div>
        <div class="documento__folio">${escapar(r.folio_receta)}<p>Cita ${escapar(r.folio_cita)}</p></div>
      </div>
      <dl class="doctor__datos">
        <dt>Fecha</dt><dd>${escapar(fechaHora(r.fecha_emision))}</dd>
        <dt>Paciente</dt><dd>${escapar(r.nombre_paciente)}</dd>
        <dt>Edad</dt><dd>${escapar(String(r.edad))} años</dd>
        <dt>Médico</dt><dd>${escapar(r.nombre_doctor)}</dd>
        <dt>Cédula profesional</dt><dd>${escapar(r.cedula_profesional)}</dd>
        <dt>Diagnóstico</dt><dd>${escapar(r.diagnostico)}</dd>
      </dl>
      <h4>Medicamentos</h4>
      ${tabla([
        { t: "Medicamento", v: (m) => `<strong>${escapar(m.nombre_medicamento)}</strong>` },
        { t: "Tratamiento", v: (m) => escapar(m.tratamiento) },
        { t: "Duración", v: (m) => escapar(m.duracion || "") },
        { t: "Indicaciones", v: (m) => escapar(m.indicaciones || "") },
      ], r.medicamentos, "Sin medicamentos.")}
      <h4>Observaciones</h4><p>${escapar(r.observaciones)}</p>
    </article>`;
}

function htmlTicket(t) {
  return `
    <article class="documento">
      <div class="documento__cabeza">
        <div><h3>Ticket</h3><p>${escapar(fechaHora(t.fecha_venta))} · Emitió: ${escapar(window.SESION.nombre)}</p></div>
        <div class="documento__folio">Venta ${escapar(String(t.id_venta).padStart(6, "0"))}<p>${escapar(t.comprador)}</p></div>
      </div>
      ${tabla([
        { t: "Concepto", v: (r) => escapar(r.concepto) },
        { t: "Tipo", v: (r) => escapar(r.tipo) },
        { t: "Cantidad", v: (r) => r.cantidad, clase: "num" },
        { t: "Subtotal", v: (r) => fmtDinero.format(r.subtotal), clase: "num" },
      ], t.renglones)}
      <p class="total">Total a pagar: ${fmtDinero.format(t.total)}</p>
    </article>`;
}

function imprimir() {
  document.body.classList.add("imprimiendo");
  window.print();
  setTimeout(() => document.body.classList.remove("imprimiendo"), 300);
}

