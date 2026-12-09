"""Acceso a datos: todas las consultas a SQL Server viven en este módulo.

Usa lo que crean los scripts de "Codigo SQL": tablas, funciones, vistas,
procedimientos almacenados y triggers. Las reglas para agendar y cancelar
citas se revisan aquí con consultas a la base (en una transacción); las
operaciones de la tercera entrega (pagar, receta, alta/baja de doctor,
ticket, consultas) llaman a los procedimientos almacenados. Los movimientos
de la bitácora de estatus los registran los triggers de la tabla Cita.
"""
import hashlib
import re
import datetime as dt
from contextlib import closing
from decimal import Decimal, ROUND_HALF_UP

import pyodbc

import config


class ReglaError(Exception):
    """Una regla de negocio no se cumple (códigos 50001-50081).

    La aplicación muestra el código y el mensaje, por ejemplo
    50002: "La cita debe agendarse con al menos 48 horas de anticipación."
    """

    def __init__(self, codigo, mensaje):
        super().__init__(mensaje)
        self.codigo = codigo
        self.mensaje = mensaje


def _driver():
    if config.DB_DRIVER:
        return config.DB_DRIVER
    disponibles = [d for d in pyodbc.drivers() if re.match(r"ODBC Driver \d+ for SQL Server", d)]
    if disponibles:
        return sorted(disponibles, key=lambda d: int(re.search(r"\d+", d).group()))[-1]
    return "SQL Server"


def conectar(autocommit=True):
    partes = [f"DRIVER={{{_driver()}}}", f"SERVER={config.DB_SERVER}", f"DATABASE={config.DB_NAME}",
              "TrustServerCertificate=yes"]
    if config.DB_USER:
        partes += [f"UID={config.DB_USER}", f"PWD={config.DB_PASSWORD}"]
    else:
        partes.append("Trusted_Connection=yes")
    # Las consultas de solo lectura usan autocommit; agendar y cancelar abren
    # la conexión con autocommit=False para manejar su propia transacción.
    return pyodbc.connect(";".join(partes), autocommit=autocommit)


def _filas(sql, *params):
    with closing(conectar()) as cn:
        cur = cn.cursor()
        cur.execute(sql, *params)
        cols = [c[0] for c in cur.description]
        return [dict(zip(cols, r)) for r in cur.fetchall()]


def pacientes():
    return _filas("""
        SELECT p.id_paciente,
               RTRIM(u.nombre + ' ' + u.apellido_paterno + ' ' + ISNULL(u.apellido_materno, '')) AS nombre
        FROM dbo.Paciente p INNER JOIN dbo.Usuario u ON u.id_usuario = p.id_usuario
        WHERE u.activo = 1
        ORDER BY u.nombre, u.apellido_paterno""")


def especialidades():
    return _filas("""
        SELECT id_especialidad, nombre, costo_consulta
        FROM dbo.Especialidad WHERE activa = 1 ORDER BY nombre""")


def doctores(id_especialidad):
    return _filas("""
        SELECT d.cedula_profesional,
               RTRIM(u.nombre + ' ' + u.apellido_paterno + ' ' + ISNULL(u.apellido_materno, '')) AS nombre,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_inicio_jornada), 2) + ':00' AS hora_inicio,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_fin_jornada), 2) + ':00'    AS hora_fin,
               c.numero AS consultorio
        FROM dbo.Doctor d
        INNER JOIN dbo.Usuario u     ON u.id_usuario = d.id_usuario
        INNER JOIN dbo.Consultorio c ON c.id_consultorio = d.id_consultorio
        WHERE d.id_especialidad = ? AND u.activo = 1
        ORDER BY u.nombre""", id_especialidad)


def agenda_doctor(cedula):
    """Próximas citas del doctor (vista vw_AgendaDoctor)."""
    return _filas("""
        SELECT folio_cita, fecha_hora_inicio, fecha_hora_fin, paciente, estatus
        FROM dbo.vw_AgendaDoctor
        WHERE cedula_profesional = ? AND fecha_hora_inicio >= CAST(GETDATE() AS DATE)
        ORDER BY fecha_hora_inicio""", cedula)


def citas_pendientes_paciente(id_paciente):
    """Citas por atender del paciente (vista vw_HistorialCitasPaciente)."""
    return _filas("""
        SELECT folio_cita, fecha_hora_inicio, doctor, especialidad, estatus
        FROM dbo.vw_HistorialCitasPaciente
        WHERE id_paciente = ?
          AND estatus IN ('Agendada pendiente de pago', 'Pagada pendiente por atender')
        ORDER BY fecha_hora_inicio""", id_paciente)


def horarios_disponibles(cedula, fecha):
    """Horas del día en que el doctor puede atender.

    fn_DoctorDisponible devuelve 'Disponible' o el motivo por el que no se puede
    (por ejemplo 'Fuera del horario del doctor (08:00 a 14:00)'); solo se
    muestran las horas en las que devuelve 'Disponible'.
    """
    dia = dt.datetime(fecha.year, fecha.month, fecha.day)
    horas = []
    with closing(conectar()) as cn:
        cur = cn.cursor()
        for hora in range(24):
            cur.execute("SELECT dbo.fn_DoctorDisponible(?, DATEADD(hh, ?, ?)) AS disponible", cedula, hora, dia)
            if cur.fetchone()[0] == 'Disponible':
                horas.append(f"{hora:02d}:00")
    return horas


def comprobante(folio):
    filas = _filas("SELECT * FROM dbo.vw_ComprobanteCita WHERE folio_cita = ?", folio)
    return filas[0] if filas else None


def _hora(h):
    return f"{h:02d}:00"


def _uno(cur, sql, *params):
    """Ejecuta una consulta y devuelve la primera fila (o None)."""
    cur.execute(sql, *params)
    return cur.fetchone()


def agendar_cita(id_paciente, cedula, inicio: dt.datetime):
    """Inserta una cita aplicando las 9 reglas. Si alguna falla, lanza ReglaError.

    Las revisiones de choque de horario, el folio y el INSERT en Cita van en
    una sola transacción: si algo falla, no se guarda nada. El movimiento en
    BitacoraEstatusCita lo registra el trigger trg_Cita_Insert.
    """
    with closing(conectar(autocommit=False)) as cn:
        cur = cn.cursor()
        try:
            ahora, min_48h, max_3m = _uno(cur, "SELECT GETDATE(), DATEADD(hh, 48, GETDATE()), DATEADD(mm, 3, GETDATE())")

            if _uno(cur, """SELECT COUNT(*) FROM dbo.Paciente p
                            INNER JOIN dbo.Usuario u ON u.id_usuario = p.id_usuario
                            WHERE p.id_paciente = ? AND u.activo = 1""", id_paciente)[0] == 0:
                raise ReglaError(50010, "El paciente no existe o está inactivo.")

            doc = _uno(cur, """SELECT d.hora_inicio_jornada, d.hora_fin_jornada, d.id_especialidad, e.costo_consulta
                               FROM dbo.Doctor d
                               INNER JOIN dbo.Usuario u      ON u.id_usuario = d.id_usuario
                               INNER JOIN dbo.Especialidad e ON e.id_especialidad = d.id_especialidad
                               WHERE d.cedula_profesional = ? AND u.activo = 1""", cedula)
            if doc is None:
                raise ReglaError(50011, "El doctor no existe o está inactivo.")
            hi, hf, id_especialidad, costo = doc

            if inicio.minute or inicio.second or inicio.microsecond:
                raise ReglaError(50012, "Las citas inician en punto (por ejemplo 09:00) y duran 1 hora.")
            # 1. Fecha pasada
            if inicio <= ahora:
                raise ReglaError(50001, "No se puede agendar una cita con fecha u hora pasada.")
            # 2. Mínimo 48 horas de anticipación
            if inicio < min_48h:
                raise ReglaError(50002, "La cita debe agendarse con al menos 48 horas de anticipación.")
            # 3. Máximo 3 meses de anticipación
            if inicio > max_3m:
                raise ReglaError(50003, "La cita no puede agendarse con más de 3 meses de anticipación.")
            # 4. Solo de lunes a viernes
            if inicio.weekday() >= 5:
                raise ReglaError(50004, "El doctor solo atiende de lunes a viernes.")
            # 5. Días festivos
            festivo = _uno(cur, "SELECT descripcion FROM dbo.DiaFestivo WHERE fecha = ?", inicio.date())
            if festivo:
                raise ReglaError(50005, f"No se atiende en día festivo ({festivo[0]}).")
            # 6. Dentro de la jornada (la cita dura 1 hora: inicia a más tardar 1 hora antes del fin)
            if inicio.hour < hi or inicio.hour > hf - 1:
                raise ReglaError(50006, f"La cita está fuera del horario del doctor ({_hora(hi)} a {_hora(hf)}).")

            # 7. Mismo doctor, mismo día y misma hora
            if _uno(cur, """SELECT COUNT(*) FROM dbo.Cita
                            WHERE cedula_profesional = ? AND estatus NOT LIKE 'Cancelada%'
                              AND fecha_hora_inicio < DATEADD(hh, 1, ?)
                              AND DATEADD(hh, 1, fecha_hora_inicio) > ?""", cedula, inicio, inicio)[0] > 0:
                raise ReglaError(50007, "El doctor ya tiene una cita agendada ese día a esa hora.")
            # 8. Cita pendiente con el mismo doctor
            if _uno(cur, """SELECT COUNT(*) FROM dbo.Cita
                            WHERE id_paciente = ? AND cedula_profesional = ?
                              AND estatus IN ('Agendada pendiente de pago', 'Pagada pendiente por atender')""",
                    id_paciente, cedula)[0] > 0:
                raise ReglaError(50008, "El paciente ya tiene una cita pendiente con este doctor; "
                                        "podrá agendar otra cuando la actual finalice.")
            # 9. El paciente no puede estar en dos citas a la misma hora
            if _uno(cur, """SELECT COUNT(*) FROM dbo.Cita
                            WHERE id_paciente = ? AND estatus NOT LIKE 'Cancelada%'
                              AND fecha_hora_inicio < DATEADD(hh, 1, ?)
                              AND DATEADD(hh, 1, fecha_hora_inicio) > ?""", id_paciente, inicio, inicio)[0] > 0:
                raise ReglaError(50009, "El paciente ya tiene otra cita a esa hora.")

            # Folio consecutivo: CIT-000001, CIT-000002, ...
            n = _uno(cur, "SELECT ISNULL(MAX(CONVERT(INT, REPLACE(folio_cita, 'CIT-', ''))), 0) + 1 FROM dbo.Cita")[0]
            folio = f"CIT-{n:06d}"

            cur.execute("""INSERT INTO dbo.Cita (folio_cita, id_paciente, cedula_profesional, fecha_solicitud,
                                                 fecha_hora_inicio, estatus)
                           VALUES (?, ?, ?, ?, ?, 'Agendada pendiente de pago')""",
                        folio, id_paciente, cedula, ahora, inicio)
            cn.commit()
            return folio
        except Exception:
            cn.rollback()
            raise


# ---------------------------------------------------------------- sesión

def hash_contrasena(contrasena):
    """SHA-256 en hexadecimal (mayúsculas), igual al que guarda la tabla Usuario."""
    return hashlib.sha256(contrasena.encode("utf-8")).hexdigest().upper()


def iniciar_sesion(nombre_usuario, contrasena):
    """Devuelve los datos del usuario si el usuario y la contraseña coinciden y está activo; si no, None."""
    filas = _filas("""
        SELECT u.id_usuario, u.nombre_usuario,
               RTRIM(u.nombre + ' ' + u.apellido_paterno + ' ' + ISNULL(u.apellido_materno, '')) AS nombre,
               r.nombre AS rol,
               (SELECT p.id_paciente FROM dbo.Paciente p WHERE p.id_usuario = u.id_usuario)      AS id_paciente,
               (SELECT d.cedula_profesional FROM dbo.Doctor d WHERE d.id_usuario = u.id_usuario) AS cedula_profesional
        FROM dbo.Usuario u
        INNER JOIN dbo.Rol r ON r.id_rol = u.id_rol
        WHERE u.nombre_usuario = ? AND u.activo = 1 AND u.contrasena_hash = ?""",
        nombre_usuario, hash_contrasena(contrasena))
    return filas[0] if filas else None


ORDEN_ROLES = {"Paciente": 1, "Doctor": 2, "Recepcionista": 3, "Cajero": 4}


def accesos_demo():
    """Algunos usuarios de cada rol para el acceso rápido de la pantalla de login:
    4 pacientes, 4 doctores y 1 usuario de cada uno de los demás roles."""
    usuarios = _filas("""
        SELECT u.id_usuario, u.nombre_usuario,
               RTRIM(u.nombre + ' ' + u.apellido_paterno + ' ' + ISNULL(u.apellido_materno, '')) AS nombre,
               r.nombre AS rol
        FROM dbo.Usuario u
        INNER JOIN dbo.Rol r ON r.id_rol = u.id_rol
        WHERE u.activo = 1
        ORDER BY u.id_usuario""")
    doctores = {f["id_usuario"]: f for f in _filas("""
        SELECT d.id_usuario, e.nombre AS especialidad,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_inicio_jornada), 2) + ':00' AS hora_inicio,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_fin_jornada), 2) + ':00'    AS hora_fin
        FROM dbo.Doctor d
        INNER JOIN dbo.Especialidad e ON e.id_especialidad = d.id_especialidad""")}
    por_rol, lista = {}, []
    for u in usuarios:
        limite = 4 if u["rol"] in ("Paciente", "Doctor") else 1
        if por_rol.get(u["rol"], 0) >= limite:
            continue
        por_rol[u["rol"]] = por_rol.get(u["rol"], 0) + 1
        d = doctores.get(u["id_usuario"], {})
        lista.append({"nombre_usuario": u["nombre_usuario"], "nombre": u["nombre"], "rol": u["rol"],
                      "especialidad": d.get("especialidad"), "hora_inicio": d.get("hora_inicio"),
                      "hora_fin": d.get("hora_fin")})
    lista.sort(key=lambda x: (ORDEN_ROLES.get(x["rol"], 5), x["nombre"]))
    return lista


# ---------------------------------------------------------------- cancelación

def mis_citas(id_paciente):
    """Todas las citas del paciente, de la más próxima a la más antigua."""
    return _filas("""
        SELECT h.folio_cita, h.fecha_hora_inicio, h.doctor, h.especialidad, h.consultorio, h.costo, h.estatus,
               h.estatus_pago, DATEADD(hh, 8, c.fecha_solicitud) AS fecha_limite_pago
        FROM dbo.vw_HistorialCitasPaciente h
        INNER JOIN dbo.Cita c ON c.folio_cita = h.folio_cita
        WHERE h.id_paciente = ?
        ORDER BY h.fecha_hora_inicio DESC""", id_paciente)


def jornada_doctor(cedula):
    filas = _filas("""
        SELECT d.cedula_profesional,
               RTRIM(u.nombre + ' ' + u.apellido_paterno + ' ' + ISNULL(u.apellido_materno, '')) AS nombre,
               e.nombre AS especialidad, c.numero AS consultorio, c.ubicacion,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_inicio_jornada), 2) + ':00' AS hora_inicio,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_fin_jornada), 2) + ':00'    AS hora_fin
        FROM dbo.Doctor d
        INNER JOIN dbo.Usuario u      ON u.id_usuario = d.id_usuario
        INNER JOIN dbo.Especialidad e ON e.id_especialidad = d.id_especialidad
        INNER JOIN dbo.Consultorio c  ON c.id_consultorio = d.id_consultorio
        WHERE d.cedula_profesional = ?""", cedula)
    return filas[0] if filas else None


def cancelar_cita(folio, id_usuario, motivo):
    """Cancela una cita pendiente. Solo puede hacerlo el paciente de la cita o su doctor.

    El porcentaje de devolución lo calcula fn_PorcentajeDevolucion; si la cita no
    estaba pagada, el monto devuelto es 0. Si no se permite, lanza ReglaError.
    """
    with closing(conectar(autocommit=False)) as cn:
        cur = cn.cursor()
        try:
            ahora = _uno(cur, "SELECT GETDATE()")[0]

            usuario = _uno(cur, """
                SELECT r.nombre,
                       (SELECT p.id_paciente FROM dbo.Paciente p WHERE p.id_usuario = u.id_usuario),
                       (SELECT d.cedula_profesional FROM dbo.Doctor d WHERE d.id_usuario = u.id_usuario)
                FROM dbo.Usuario u
                INNER JOIN dbo.Rol r ON r.id_rol = u.id_rol
                WHERE u.id_usuario = ? AND u.activo = 1""", id_usuario)
            if usuario is None:
                raise ReglaError(50020, "El usuario no existe o está inactivo.")
            rol, id_paciente_usuario, cedula_usuario = usuario

            cita = _uno(cur, """
                SELECT c.id_paciente, c.cedula_profesional, c.fecha_hora_inicio, c.estatus,
                       d.id_especialidad, e.costo_consulta
                FROM dbo.Cita c
                INNER JOIN dbo.Doctor d       ON d.cedula_profesional = c.cedula_profesional
                INNER JOIN dbo.Especialidad e ON e.id_especialidad = d.id_especialidad
                WHERE c.folio_cita = ?""", folio)
            if cita is None:
                raise ReglaError(50021, "La cita no existe.")
            id_paciente, cedula, inicio, estatus, id_especialidad, costo = cita

            # ¿Quién cancela? El paciente de la cita o su doctor
            tipo = None
            if rol == "Paciente" and id_paciente_usuario == id_paciente:
                tipo = "Paciente"
            if rol == "Doctor" and cedula_usuario == cedula:
                tipo = "Doctor"
            if tipo is None:
                raise ReglaError(50022, "Solo el paciente o el doctor de la cita pueden cancelarla.")
            if estatus not in ("Agendada pendiente de pago", "Pagada pendiente por atender"):
                raise ReglaError(50023, f"Solo se pueden cancelar citas pendientes; esta cita está como «{estatus}».")
            if inicio <= ahora:
                raise ReglaError(50024, "La cita ya inició o ya pasó; no se puede cancelar.")

            # Porcentaje de devolución (función de la base) y monto (solo si estaba pagada)
            porcentaje = _uno(cur, "SELECT dbo.fn_PorcentajeDevolucion(?, ?)", folio, tipo)[0]
            pagada = _uno(cur, """SELECT COUNT(*) FROM dbo.PagoCita
                                  WHERE folio_cita = ? AND estatus_pago = 'Pagado'""", folio)[0] > 0
            monto = Decimal("0.00")
            if pagada:
                monto = (Decimal(costo) * porcentaje / 100).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)

            # La política de cancelación solo aplica cuando cancela el paciente
            nuevo_estatus = "Cancelada paciente" if tipo == "Paciente" else "Cancelada doctor"
            aplica_politica = 1 if tipo == "Paciente" else 0
            motivo = (motivo or "").strip() or None

            cur.execute("""INSERT INTO dbo.CancelacionCita (folio_cita, tipo_cancelacion, aplica_politica, motivo,
                                                            fecha_cancelacion, monto_devuelto)
                           VALUES (?, ?, ?, ?, ?, ?)""", folio, tipo, aplica_politica, motivo, ahora, monto)
            # el trigger trg_Cita_Update registra el cambio en la bitácora (con la política y el monto)
            cur.execute("UPDATE dbo.Cita SET estatus = ? WHERE folio_cita = ?", nuevo_estatus, folio)
            if monto > 0:
                cur.execute("UPDATE dbo.PagoCita SET estatus_pago = 'Reembolsado' WHERE folio_cita = ?", folio)
            cn.commit()
            return {"folio_cita": folio, "tipo_cancelacion": tipo, "estatus": nuevo_estatus,
                    "porcentaje": porcentaje, "monto_devuelto": monto, "estaba_pagada": 1 if pagada else 0}
        except Exception:
            cn.rollback()
            raise


# ================================================================ tercera entrega
# Operaciones con procedimientos almacenados. Si el procedimiento lanza THROW
# con un código 5xxxx, se convierte en ReglaError.

def _regla(e):
    """Si el error de SQL Server viene de un THROW con código 5xxxx, lo convierte en ReglaError."""
    texto = " ".join(str(a) for a in e.args)
    m = re.search(r"\[SQL Server\]([^\[]*?)\s*\((5\d{4})\)", texto)
    return ReglaError(int(m.group(2)), m.group(1).strip()) if m else e


def _sp(sql, *params):
    """Ejecuta un procedimiento almacenado y devuelve las filas de su resultado."""
    with closing(conectar()) as cn:
        cur = cn.cursor()
        try:
            cur.execute(sql, *params)
        except pyodbc.Error as e:
            raise _regla(e) from None
        if cur.description is None:
            return []
        cols = [c[0] for c in cur.description]
        return [dict(zip(cols, r)) for r in cur.fetchall()]


def actualizar_estatus():
    """sp_ActualizarEstatusCitas: falta de pago (8 horas) y 'No acudio' cuando ya pasó el día."""
    _sp("EXEC dbo.sp_ActualizarEstatusCitas")


def pagar_cita(folio, metodo, id_usuario):
    return _sp("EXEC dbo.sp_PagarCita ?, ?, ?", folio, metodo, id_usuario)[0]


def generar_receta(folio, id_usuario, diagnostico, observaciones, medicamentos):
    """sp_GenerarReceta y luego un INSERT en DetalleReceta por cada medicamento.

    Todo va en una sola transacción: si algo falla, no se guarda la receta.
    """
    with closing(conectar(autocommit=False)) as cn:
        cur = cn.cursor()
        try:
            # esta consulta abre la transacción antes de llamar al procedimiento
            fila = _uno(cur, "SELECT id_paciente FROM dbo.Cita WHERE folio_cita = ?", folio)
            id_paciente = fila[0] if fila else None
            cur.execute("EXEC dbo.sp_GenerarReceta ?, ?, ?, ?", folio, id_usuario, diagnostico, observaciones)
            folio_receta = cur.fetchone()[0]
            for m in medicamentos:
                cur.execute("""INSERT INTO dbo.DetalleReceta (folio_cita, id_paciente, nombre_medicamento, dosis,
                                                              frecuencia, duracion, indicaciones)
                               VALUES (?, ?, ?, ?, ?, ?, ?)""",
                            folio, id_paciente, m["nombre_medicamento"], m["dosis"], m["frecuencia"],
                            m.get("duracion") or None, m.get("indicaciones") or None)
            cn.commit()
            return folio_receta
        except pyodbc.Error as e:
            cn.rollback()
            raise _regla(e) from None


def receta(folio_receta):
    filas = _filas("SELECT * FROM dbo.vw_RecetaMedica WHERE folio_receta = ?", folio_receta)
    if not filas:
        return None
    r = filas[0]
    r["medicamentos"] = _filas("""SELECT nombre_medicamento, dosis + ', ' + frecuencia AS tratamiento, duracion, indicaciones
                                  FROM dbo.vw_RecetaMedicamentos WHERE folio_receta = ?
                                  ORDER BY nombre_medicamento""", folio_receta)
    return r


def recetas_del_medico(doctor):
    """Recetas emitidas por el médico (nombre completo o cédula), con las vistas
    vw_RecetaMedica y vw_RecetaMedicamentos; agrupa los medicamentos de cada receta."""
    recetas = {}
    for f in _filas("""
        SELECT r.folio_receta AS num_receta, r.fecha_emision AS fecha, r.nombre_paciente, r.nombre_doctor,
               r.diagnostico, m.nombre_medicamento AS medicamento, m.dosis + ', ' + m.frecuencia AS tratamiento,
               m.duracion, r.observaciones
        FROM dbo.vw_RecetaMedica r
        LEFT JOIN dbo.vw_RecetaMedicamentos m ON m.folio_receta = r.folio_receta
        WHERE r.cedula_profesional = ? OR r.nombre_doctor = ?
        ORDER BY r.fecha_emision DESC, m.nombre_medicamento""", doctor, doctor):
        r = recetas.setdefault(f["num_receta"], {k: f[k] for k in ("num_receta", "fecha", "nombre_paciente",
                                                                   "nombre_doctor", "diagnostico", "observaciones")})
        r.setdefault("medicamentos", [])
        if f["medicamento"]:
            r["medicamentos"].append({"medicamento": f["medicamento"], "tratamiento": f["tratamiento"],
                                      "duracion": f["duracion"]})
    return list(recetas.values())


def citas_del_medico(nombre_doctor):
    """Solo las citas atendidas y las pendientes por atender del médico (vista vw_AgendaDoctor)."""
    return _filas("""
        SELECT folio_cita, fecha_hora_inicio, paciente, doctor, estatus
        FROM dbo.vw_AgendaDoctor
        WHERE doctor = ? AND estatus IN ('Atendida', 'Pagada pendiente por atender')
        ORDER BY fecha_hora_inicio""", nombre_doctor)


def pacientes_del_doctor(cedula):
    return _filas("""
        SELECT DISTINCT p.id_paciente,
               RTRIM(u.nombre + ' ' + u.apellido_paterno + ' ' + ISNULL(u.apellido_materno, '')) AS nombre
        FROM dbo.Cita c
        INNER JOIN dbo.Paciente p ON p.id_paciente = c.id_paciente
        INNER JOIN dbo.Usuario u  ON u.id_usuario = p.id_usuario
        WHERE c.cedula_profesional = ?
        ORDER BY nombre""", cedula)


def bitacora_paciente(paciente):
    """Bitácora de las citas del paciente (id_paciente o nombre completo), vista vw_BitacoraCitasPaciente."""
    return _filas("""
        SELECT id_bitacora, fecha_movimiento, folio_cita, fecha_cita, estatus_cita, nombre_doctor,
               especialidad, costo, nombre_paciente, diagnostico
        FROM dbo.vw_BitacoraCitasPaciente
        WHERE CONVERT(VARCHAR(20), id_paciente) = ? OR nombre_paciente = ?
        ORDER BY id_bitacora""", str(paciente), str(paciente))


def doctores_todos():
    return _filas("""
        SELECT d.cedula_profesional,
               RTRIM(u.nombre + ' ' + u.apellido_paterno + ' ' + ISNULL(u.apellido_materno, '')) AS nombre,
               e.nombre AS especialidad, c.numero AS consultorio,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_inicio_jornada), 2) + ':00' AS hora_inicio,
               RIGHT('0' + CONVERT(VARCHAR(2), d.hora_fin_jornada), 2) + ':00'    AS hora_fin,
               u.activo,
               (SELECT COUNT(*) FROM dbo.Cita ci WHERE ci.cedula_profesional = d.cedula_profesional
                  AND ci.estatus IN ('Agendada pendiente de pago', 'Pagada pendiente por atender')) AS citas_pendientes
        FROM dbo.Doctor d
        INNER JOIN dbo.Usuario u      ON u.id_usuario = d.id_usuario
        INNER JOIN dbo.Especialidad e ON e.id_especialidad = d.id_especialidad
        INNER JOIN dbo.Consultorio c  ON c.id_consultorio = d.id_consultorio
        ORDER BY u.activo DESC, e.nombre, u.nombre""")


def consultorios():
    return _filas("SELECT id_consultorio, numero, ubicacion FROM dbo.Consultorio WHERE activo = 1 ORDER BY numero")


def alta_doctor(d):
    return _sp("EXEC dbo.sp_AltaDoctor ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?",
               d["nombre"], d["apellido_paterno"], d.get("apellido_materno") or None, d["curp"].upper(),
               d.get("sexo") or None, d["fecha_nacimiento"], d["correo"], d.get("telefono") or None,
               d["nombre_usuario"], hash_contrasena(d["contrasena"]), d["cedula_profesional"],
               d["id_especialidad"], d["id_consultorio"], d["hora_inicio"], d["hora_fin"])[0]


def baja_doctor(cedula):
    """DELETE sobre Doctor: el trigger trg_Doctor_Delete (INSTEAD OF DELETE) revisa que no tenga
    citas pendientes y hace la baja lógica (usuario inactivo); no se borra nada."""
    if not _filas("""SELECT 1 AS x FROM dbo.Doctor d INNER JOIN dbo.Usuario u ON u.id_usuario = d.id_usuario
                     WHERE d.cedula_profesional = ? AND u.activo = 1""", cedula):
        raise ReglaError(50060, "El doctor no existe o ya está dado de baja.")
    with closing(conectar()) as cn:
        try:
            cn.cursor().execute("DELETE FROM dbo.Doctor WHERE cedula_profesional = ?", cedula)
        except pyodbc.Error as e:
            raise _regla(e) from None
    return {"cedula_profesional": cedula, "resultado": "Dado de baja"}


def ventas():
    return _filas("""
        SELECT id_venta, fecha_venta, ISNULL(nombre_comprador, 'Público en general') AS comprador, estatus, total
        FROM dbo.Venta ORDER BY fecha_venta DESC""")


def ticket(id_venta):
    """Servicios y medicamentos de la venta y el total a pagar con la función fn_TotalVenta."""
    filas = _filas("""
        SELECT v.id_venta, v.fecha_venta, ISNULL(v.nombre_comprador, 'Público en general') AS comprador,
               'Servicio' AS tipo, s.nombre AS concepto, ds.cantidad, ds.subtotal, dbo.fn_TotalVenta(v.id_venta) AS total
        FROM dbo.Venta v
        INNER JOIN dbo.DetalleServicio ds ON ds.id_venta = v.id_venta
        INNER JOIN dbo.Servicio s         ON s.id_servicio = ds.id_servicio
        WHERE v.id_venta = ?
        UNION ALL
        SELECT v.id_venta, v.fecha_venta, ISNULL(v.nombre_comprador, 'Público en general'),
               'Medicamento', m.nombre, dm.cantidad, dm.subtotal, dbo.fn_TotalVenta(v.id_venta)
        FROM dbo.Venta v
        INNER JOIN dbo.DetalleMedicamento dm ON dm.id_venta = v.id_venta
        INNER JOIN dbo.Medicamento m         ON m.id_medicamento = dm.id_medicamento
        WHERE v.id_venta = ?""", id_venta, id_venta)
    if not filas:
        return None
    f0 = filas[0]
    return {"id_venta": f0["id_venta"], "fecha_venta": f0["fecha_venta"], "comprador": f0["comprador"],
            "total": f0["total"],
            "renglones": [{k: f[k] for k in ("tipo", "concepto", "cantidad", "subtotal")} for f in filas]}

