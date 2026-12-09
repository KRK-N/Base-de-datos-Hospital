// Iniciar sesión con usuario y contraseña (se validan contra la tabla Usuario).
const form = $("#form-login");
const error = $("#login-error");
const boton = $("#btn-entrar");

form.addEventListener("submit", async (ev) => {
  ev.preventDefault();
  error.textContent = "";
  const usuario = $("#usuario").value.trim();
  const contrasena = $("#contrasena").value;
  if (!usuario || !contrasena) {
    error.textContent = "Escribe tu usuario y tu contraseña.";
    return;
  }
  boton.disabled = true;
  boton.textContent = "Entrando…";
  try {
    const { status, datos } = await pedir("/api/login", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ usuario, contrasena }),
    });
    if (status === 200 && datos.ok) {
      window.location.href = "/";
      return;
    }
    error.textContent = datos.mensaje || "No se pudo iniciar sesión.";
  } catch (e) {
    error.textContent = "No se pudo conectar con el servidor o con la base de datos.";
  }
  boton.disabled = false;
  boton.textContent = "Entrar";
});

// Usuarios de prueba: un clic llena el formulario
async function cargarAccesos() {
  const cont = $("#accesos");
  if (!cont) return;
  try {
    const { datos } = await pedir("/api/accesos-demo");
    const grupos = {};
    datos.forEach((u) => { (grupos[u.rol] = grupos[u.rol] || []).push(u); });
    cont.innerHTML = Object.entries(grupos).map(([rol, us]) => `
      <div class="accesos__grupo">
        <h3>${escapar(rol)}</h3>
        ${us.map((u) => `
          <button type="button" class="acceso" data-usuario="${escapar(u.nombre_usuario)}">
            <span class="acceso__nombre">${escapar(u.nombre)}</span>
            <span class="acceso__extra">${escapar(u.especialidad ? `${u.especialidad}, ${u.hora_inicio}–${u.hora_fin}` : u.nombre_usuario)}</span>
          </button>`).join("")}
      </div>`).join("");
  } catch {
    cont.innerHTML = `<p class="vacio">No se pudo cargar la lista. Revisa la conexión con la base de datos.</p>`;
  }
}

$("#accesos")?.addEventListener("click", (ev) => {
  const b = ev.target.closest(".acceso");
  if (!b) return;
  $("#usuario").value = b.dataset.usuario;
  $("#contrasena").value = window.CONTRASENA_DEMO || "";
  $("#btn-entrar").focus();
});

cargarAccesos();
