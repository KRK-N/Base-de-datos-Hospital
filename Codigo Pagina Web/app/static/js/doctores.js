// Dar de alta y baja un doctor (sp_AltaDoctor; la baja la hace el trigger trg_Doctor_Delete).
const aviso = $("#aviso");
let doctores = [];

async function cargar() {
  const { datos } = await pedir("/api/doctores-todos");
  doctores = datos;
  $("#doctores").innerHTML = tabla([
    { t: "Doctor", v: (d) => `<strong>${escapar(d.nombre)}</strong><span class="sub">Cédula ${escapar(d.cedula_profesional)}</span>` },
    { t: "Especialidad", v: (d) => escapar(d.especialidad) },
    { t: "Jornada", v: (d) => `${escapar(d.hora_inicio)} a ${escapar(d.hora_fin)}` },
    { t: "Consultorio", v: (d) => escapar(d.consultorio) },
    { t: "Citas pendientes", v: (d) => d.citas_pendientes, clase: "num" },
    { t: "Estado", v: (d) => d.activo ? "Activo" : `<span class="etiqueta etiqueta--gris">Dado de baja</span>` },
    { t: "", v: (d, i) => d.activo ? `<button type="button" class="boton-chico boton-chico--peligro" data-i="${i}">Dar de baja</button>` : "" },
  ], doctores);
}

$("#doctores").addEventListener("click", (ev) => {
  const b = ev.target.closest("[data-i]");
  if (!b) return;
  const d = doctores[Number(b.dataset.i)];
  dialogo({
    titulo: `Dar de baja a ${d.nombre}`,
    html: `<p>El doctor quedará inactivo y ya no aparecerá para agendar. Se conservan su usuario y su historial.</p>`,
    botones: [
      { texto: "Volver", clase: "boton--secundario" },
      { texto: "Dar de baja", clase: "boton--peligro", accion: async (cerrar, error) => {
        const { status, datos } = await enviar(`/api/doctores/${encodeURIComponent(d.cedula_profesional)}/baja`);
        if (status !== 200 || !datos.ok) { error(`${datos.mensaje}${datos.codigo ? ` (código ${datos.codigo})` : ""}`); return; }
        cerrar();
        avisoOk(aviso, "Doctor dado de baja", `${d.nombre} quedó inactivo.`);
        cargar();
      } },
    ],
  });
});

async function catalogos() {
  const [esp, cons] = await Promise.all([pedir("/api/especialidades-todas"), pedir("/api/consultorios")]);
  $("#a-esp").innerHTML = `<option value="">Selecciona</option>` + esp.datos.map((e) => `<option value="${e.id_especialidad}">${escapar(e.nombre)}</option>`).join("");
  $("#a-cons").innerHTML = `<option value="">Selecciona</option>` + cons.datos.map((c) => `<option value="${c.id_consultorio}">${escapar(c.numero)} (${escapar(c.ubicacion || "")})</option>`).join("");
  const h = (desde, hasta, sel) => Array.from({ length: hasta - desde + 1 }, (_, k) => desde + k)
    .map((x) => `<option value="${x}" ${x === sel ? "selected" : ""}>${String(x).padStart(2, "0")}:00</option>`).join("");
  $("#a-hi").innerHTML = h(0, 23, 14);
  $("#a-hf").innerHTML = h(1, 24, 20);
}

$("#form-alta").addEventListener("submit", async (ev) => {
  ev.preventDefault();
  const d = {};
  ev.target.querySelectorAll("input, select").forEach((c) => { d[c.name] = c.value.trim(); });
  const { status, datos } = await enviar("/api/doctores", d);
  if (status === 200 && datos.ok) {
    avisoOk(aviso, "Doctor dado de alta", `${d.nombre} ${d.apellido_paterno} ya puede iniciar sesión con el usuario «${d.nombre_usuario}».`);
    ev.target.reset();
    catalogos();
    cargar();
  } else {
    avisoError(aviso, datos.regla || "No se pudo dar de alta", datos.mensaje, datos.codigo);
  }
});

catalogos();
cargar();
