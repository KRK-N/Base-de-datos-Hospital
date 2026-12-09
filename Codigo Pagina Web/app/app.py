""" http://127.0.0.1:5000 """
import datetime as dt
import re
import time
from decimal import Decimal
from functools import wraps

from flask import Flask, jsonify, redirect, render_template, request, session, url_for

import config
import db

app = Flask(__name__)
app.secret_key = config.SECRET_KEY

REGLAS = {
    50001: "Cita con fecha pasada",
    50002: "Cita con menos de 48 horas de anticipación",
    50003: "Cita con más de 3 meses de anticipación",
    50004: "Cita fuera de los días del doctor (fin de semana)",
    50005: "Cita en día festivo",
    50006: "Cita fuera del horario del doctor",
    50007: "Mismo día, misma hora, mismo doctor",
    50008: "Cita pendiente con el mismo doctor",
    50009: "El paciente ya tiene otra cita a esa hora",
    50010: "Paciente inválido",
    50011: "Doctor inválido",
    50012: "Hora inválida",
    50020: "Usuario inválido",
    50021: "La cita no existe",
    50022: "Sin permiso para cancelar",
    50023: "La cita no está pendiente",
    50024: "La cita ya pasó",
    50030: "La cita no existe",
    50031: "La cita no está pendiente de pago",
    50032: "Venció el plazo de pago",
    50033: "Método de pago no válido",
    50034: "Sin permiso para pagar",
    50040: "La cita no existe",
    50041: "No es tu cita",
    50042: "La cita no está pagada",
    50043: "No es el día de la cita",
    50044: "Falta el diagnóstico",
    50050: "Faltan datos",
    50051: "CURP no válida",
    50052: "Usuario, correo o CURP repetidos",
    50053: "Cédula no válida",
    50054: "Especialidad no válida",
    50055: "Jornada no válida",
    50056: "Consultorio no válido",
    50057: "Consultorio ocupado",
    50060: "Doctor inexistente o dado de baja",
    50061: "El doctor tiene citas pendientes",
}

# Qué puede hacer cada rol en esta versión
PANTALLA = {"Paciente": "index.html", "Recepcionista": "index.html", "Doctor": "doctor.html",
            "Administrador": "tickets.html"}


def _json(valor):
    """Convierte fechas y decimales de SQL Server a tipos serializables."""
    if isinstance(valor, list):
        return [_json(v) for v in valor]
    if isinstance(valor, dict):
        return {k: _json(v) for k, v in valor.items()}
    if isinstance(valor, (dt.datetime, dt.date, dt.time)):
        return valor.isoformat()
    if isinstance(valor, Decimal):
        return float(valor)
    return valor


def _error(mensaje, status=400, **extra):
    return jsonify({"ok": False, "mensaje": mensaje, **extra}), status


def usuario_actual():
    return session.get("usuario")


def requiere(*roles):
    """Protege una ruta de la API: exige sesión y, si se indican, alguno de los roles."""
    def deco(f):
        @wraps(f)
        def envuelta(*args, **kwargs):
            u = usuario_actual()
            if not u:
                return _error("Tu sesión terminó. Vuelve a iniciar sesión.", 401)
            if roles and u["rol"] not in roles:
                return _error("Tu perfil no tiene permiso para esta acción.", 403)
            try:
                return f(*args, **kwargs)
            except db.ReglaError as e:
                return _error(e.mensaje, 409, codigo=e.codigo, regla=REGLAS.get(e.codigo, "Regla de negocio"))
        return envuelta
    return deco


# ------------------------------------------------------------------ páginas

@app.get("/")
def inicio():
    u = usuario_actual()
    if not u:
        return redirect(url_for("login"))
    return render_template(PANTALLA.get(u["rol"], "sin_modulos.html"), usuario=u)


@app.get("/login")
def login():
    if usuario_actual():
        return redirect(url_for("inicio"))
    return render_template("login.html", mostrar_demo=config.MOSTRAR_ACCESOS_DEMO,
                           contrasena_demo=config.CONTRASENA_DEMO)


@app.get("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))


# ------------------------------------------------------------------ sesión

@app.post("/api/login")
def api_login():
    datos = request.get_json(silent=True) or {}
    usuario = str(datos.get("usuario", "")).strip()
    contrasena = str(datos.get("contrasena", ""))
    if not usuario or not contrasena:
        return _error("Escribe tu usuario y tu contraseña.")
    u = db.iniciar_sesion(usuario, contrasena)
    if not u:
        return _error("Usuario o contraseña incorrectos.", 401)
    session.clear()
    session["usuario"] = _json(u)
    return jsonify({"ok": True, "usuario": session["usuario"]})


@app.get("/api/accesos-demo")
def api_accesos_demo():
    if not config.MOSTRAR_ACCESOS_DEMO:
        return jsonify([])
    return jsonify(_json(db.accesos_demo()))


# ------------------------------------------------------------------ catálogos y agenda

@app.get("/api/pacientes")
@requiere("Recepcionista")
def api_pacientes():
    return jsonify(_json(db.pacientes()))


@app.get("/api/especialidades")
@requiere("Paciente", "Recepcionista")
def api_especialidades():
    return jsonify(_json(db.especialidades()))


@app.get("/api/doctores")
@requiere("Paciente", "Recepcionista")
def api_doctores():
    id_esp = request.args.get("especialidad", type=int)
    if not id_esp:
        return _error("Indica la especialidad.")
    return jsonify(_json(db.doctores(id_esp)))


@app.get("/api/agenda")
@requiere("Paciente", "Recepcionista")
def api_agenda():
    cedula = request.args.get("cedula", "").strip()
    if not cedula:
        return _error("Indica el doctor.")
    return jsonify(_json(db.agenda_doctor(cedula)))


@app.get("/api/pendientes")
@requiere("Paciente", "Recepcionista")
def api_pendientes():
    u = usuario_actual()
    id_paciente = u["id_paciente"] if u["rol"] == "Paciente" else request.args.get("paciente", type=int)
    if not id_paciente:
        return _error("Indica el paciente.")
    return jsonify(_json(db.citas_pendientes_paciente(id_paciente)))


@app.get("/api/disponibles")
@requiere("Paciente", "Recepcionista")
def api_disponibles():
    cedula = request.args.get("cedula", "").strip()
    try:
        fecha = dt.date.fromisoformat(request.args.get("fecha", ""))
    except ValueError:
        return _error("Fecha inválida.")
    if not cedula:
        return _error("Indica el doctor.")
    return jsonify(db.horarios_disponibles(cedula, fecha))


@app.post("/api/citas")
@requiere("Paciente", "Recepcionista")
def api_agendar():
    u = usuario_actual()
    datos = request.get_json(silent=True) or {}
    if u["rol"] == "Paciente":
        datos["id_paciente"] = u["id_paciente"]      # un paciente solo agenda para sí mismo
    faltan = [c for c in ("id_paciente", "cedula_profesional", "fecha", "hora") if not str(datos.get(c, "")).strip()]
    if faltan:
        return _error("Completa todos los campos: " + ", ".join(faltan) + ".", campos=faltan)
    try:
        id_paciente = int(datos["id_paciente"])
        fecha = dt.date.fromisoformat(datos["fecha"])
        hora = dt.time.fromisoformat(datos["hora"])
    except ValueError:
        return _error("El formato de la fecha o la hora no es válido.")

    inicio = dt.datetime.combine(fecha, hora)
    try:
        folio = db.agendar_cita(id_paciente, datos["cedula_profesional"].strip(), inicio)
    except db.ReglaError as e:
        return _error(e.mensaje, 409, codigo=e.codigo, regla=REGLAS.get(e.codigo, "Regla de negocio"))
    return jsonify({"ok": True, "folio": folio, "comprobante": _json(db.comprobante(folio))}), 201


# ------------------------------------------------------------------ citas del paciente y del doctor

@app.get("/api/mis-citas")
@requiere("Paciente")
def api_mis_citas():
    return jsonify(_json(db.mis_citas(usuario_actual()["id_paciente"])))


@app.get("/api/mi-agenda")
@requiere("Doctor")
def api_mi_agenda():
    ced = usuario_actual()["cedula_profesional"]
    return jsonify({"doctor": _json(db.jornada_doctor(ced)), "citas": _json(db.agenda_doctor(ced))})


@app.post("/api/citas/<folio>/cancelar")
@requiere("Paciente", "Doctor")
def api_cancelar(folio):
    datos = request.get_json(silent=True) or {}
    motivo = str(datos.get("motivo", "")).strip()[:250]
    try:
        r = db.cancelar_cita(folio, usuario_actual()["id_usuario"], motivo)
    except db.ReglaError as e:
        return _error(e.mensaje, 409, codigo=e.codigo, regla=REGLAS.get(e.codigo, "Regla de negocio"))
    return jsonify({"ok": True, "cancelacion": _json(r)})


# ================================================================== tercera entrega

_revision = {"t": 0.0}


@app.before_request
def actualizar_estatus():
    """Cada minuto ejecuta sp_ActualizarEstatusCitas (falta de pago y 'No acudio')."""
    if request.path.startswith("/api/") and time.time() - _revision["t"] > 60:
        _revision["t"] = time.time()
        try:
            db.actualizar_estatus()
        except Exception:
            pass


def _pagina(nombre, *roles):
    u = usuario_actual()
    if not u:
        return redirect(url_for("login"))
    if u["rol"] not in roles:
        return redirect(url_for("inicio"))
    return render_template(nombre, usuario=u)


@app.get("/recetas")
def pagina_recetas():
    return _pagina("recetas.html", "Doctor")


@app.get("/doctores")
def pagina_doctores():
    return _pagina("doctores.html", "Recepcionista", "Administrador")


@app.get("/tickets")
def pagina_tickets():
    return _pagina("tickets.html", "Recepcionista", "Administrador")


# ---------- actualizar estatus: pagar la cita ----------
@app.post("/api/citas/<folio>/pagar")
@requiere("Paciente")
def api_pagar(folio):
    metodo = str((request.get_json(silent=True) or {}).get("metodo_pago", "")).strip()
    return jsonify({"ok": True, "pago": _json(db.pagar_cita(folio, metodo, usuario_actual()["id_usuario"]))})


# ---------- generar receta ----------
@app.post("/api/citas/<folio>/receta")
@requiere("Doctor")
def api_receta_nueva(folio):
    datos = request.get_json(silent=True) or {}
    meds = []
    for m in datos.get("medicamentos") or []:
        fila = {k: str(m.get(k) or "").strip()[:500 if k == "indicaciones" else 120]
                for k in ("nombre_medicamento", "dosis", "frecuencia", "duracion", "indicaciones")}
        if any(fila.values()):
            if not (fila["nombre_medicamento"] and fila["dosis"] and fila["frecuencia"]):
                return _error("Cada medicamento necesita nombre, dosis y frecuencia.")
            meds.append(fila)
    nombres = [m["nombre_medicamento"].lower() for m in meds]
    if len(nombres) != len(set(nombres)):
        return _error("Hay un medicamento repetido en la receta.")
    folio_receta = db.generar_receta(folio, usuario_actual()["id_usuario"],
                                     str(datos.get("diagnostico", "")).strip()[:1000],
                                     str(datos.get("observaciones", "")).strip()[:1000], meds)
    return jsonify({"ok": True, "receta": _json(db.receta(folio_receta))})


@app.get("/api/recetas")
@requiere("Doctor")
def api_recetas():
    return jsonify(_json(db.recetas_del_medico(usuario_actual()["cedula_profesional"])))


@app.get("/api/recetas/<folio_receta>")
@requiere("Doctor")
def api_receta(folio_receta):
    r = db.receta(folio_receta)
    if not r or r["cedula_profesional"] != usuario_actual()["cedula_profesional"]:
        return _error("No se encontró la receta.", 404)
    return jsonify({"ok": True, "receta": _json(r)})


# ---------- citas del médico y bitácora de sus pacientes ----------
@app.get("/api/citas-del-medico")
@requiere("Doctor")
def api_citas_del_medico():
    return jsonify(_json(db.citas_del_medico(usuario_actual()["nombre"])))


@app.get("/api/mis-pacientes")
@requiere("Doctor")
def api_mis_pacientes():
    return jsonify(_json(db.pacientes_del_doctor(usuario_actual()["cedula_profesional"])))


@app.get("/api/pacientes/<int:id_paciente>/bitacora")
@requiere("Doctor")
def api_bitacora_paciente(id_paciente):
    if id_paciente not in [p["id_paciente"] for p in db.pacientes_del_doctor(usuario_actual()["cedula_profesional"])]:
        return _error("Este paciente no tiene citas contigo.", 403)
    return jsonify(_json(db.bitacora_paciente(id_paciente)))


# ---------- alta y baja de doctor ----------
@app.get("/api/doctores-todos")
@requiere("Recepcionista", "Administrador")
def api_doctores_todos():
    return jsonify(_json(db.doctores_todos()))


@app.get("/api/consultorios")
@requiere("Recepcionista", "Administrador")
def api_consultorios():
    return jsonify(_json(db.consultorios()))


@app.get("/api/especialidades-todas")
@requiere("Recepcionista", "Administrador")
def api_especialidades_todas():
    return jsonify(_json(db.especialidades()))


@app.post("/api/doctores")
@requiere("Recepcionista", "Administrador")
def api_alta_doctor():
    d = {k: str(v).strip() for k, v in (request.get_json(silent=True) or {}).items()}
    obligatorios = ("nombre", "apellido_paterno", "curp", "fecha_nacimiento", "correo", "nombre_usuario",
                    "contrasena", "cedula_profesional", "id_especialidad", "id_consultorio", "hora_inicio", "hora_fin")
    if any(not d.get(c) for c in obligatorios):
        return _error("Completa todos los campos marcados con *.")
    if len(d["contrasena"]) < 8:
        return _error("La contraseña debe tener al menos 8 caracteres.")
    if not re.match(r"^[^@\s]+@[^@\s]+\.[^@\s]+$", d["correo"]):
        return _error("El correo no tiene un formato válido.")
    try:
        d["fecha_nacimiento"] = dt.date.fromisoformat(d["fecha_nacimiento"])
        for c in ("id_especialidad", "id_consultorio", "hora_inicio", "hora_fin"):
            d[c] = int(d[c])
    except ValueError:
        return _error("Revisa la fecha de nacimiento, la especialidad, el consultorio y la jornada.")
    return jsonify({"ok": True, "doctor": _json(db.alta_doctor(d))})


@app.post("/api/doctores/<cedula>/baja")
@requiere("Recepcionista", "Administrador")
def api_baja_doctor(cedula):
    return jsonify({"ok": True, "baja": _json(db.baja_doctor(cedula))})


# ---------- ticket ----------
@app.get("/api/ventas")
@requiere("Recepcionista", "Administrador")
def api_ventas():
    return jsonify(_json(db.ventas()))


@app.get("/api/ventas/<int:id_venta>/ticket")
@requiere("Recepcionista", "Administrador")
def api_ticket(id_venta):
    t = db.ticket(id_venta)
    if not t:
        return _error("La venta no tiene servicios ni medicamentos.", 404)
    return jsonify({"ok": True, "ticket": _json(t)})


if __name__ == "__main__":
    app.run(debug=True)
