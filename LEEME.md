# Tercera entrega — Sistema Gestor de Citas, Farmacia y Servicios Hospitalarios

Equipo EQ1 · 3CV3 · Bases de Datos

Este paquete parte del de la **segunda entrega** y le agrega solo lo que pide la tercera.

## Contenido

| Carpeta | Qué contiene |
|---|---|
| `Codigo SQL/` | `HospitalDB_completo.sql`: toda la base en un solo archivo (tablas, bitácoras, 4 funciones, 6 vistas, 4 procedimientos y 3 triggers). `Datos.sql`: los inserts de prueba. Aquí también va el `Respaldo.bak` que generas en el paso 1. |
| `Codigo Pagina Web/app/` | La aplicación web (Flask) de la segunda entrega más las pantallas nuevas. |
| `Capturas de Pantalla/` | Aquí van las capturas de médico, paciente y recepcionista (o un video corto). `GUIA_CAPTURAS.md` dice cuáles tomar. |
| `Documentacion/` | El documento de la segunda entrega, los diagramas y el modelo, como base para el reporte en PDF de las entregas 1, 2 y 3. |

## Qué se agregó en la tercera entrega

| Rubro | Objeto de la base | Dónde se ve en la página |
|---|---|---|
| Cancelar cita: <24 h 0 %, <48 h 50 %, >48 h 100 %; cancelación del doctor 100 % | `fn_PorcentajeDevolucion` (segunda entrega) + `trg_Cita_Update` guarda la política y el monto en la bitácora | Paciente: *Mis citas* > Cancelar · Doctor: *Mi agenda* > Cancelar |
| Falta de pago después de 8 horas cambia el estatus | `sp_ActualizarEstatusCitas` (pasa a *Cancelada falta de pago*) | Se ejecuta solo: la app lo llama como máximo una vez por minuto |
| Pagar cita (pendiente por pagar → pendiente por atender) | `sp_PagarCita` | Paciente: *Mis citas* > Pagar |
| Pendiente por atender → no acudió cuando ya pasó el día | `sp_ActualizarEstatusCitas` | Se ejecuta solo |
| Alta y baja de doctor (la baja revisa que no tenga citas asignadas y no borra al usuario ni su historial) | Alta: `sp_AltaDoctor`. Baja: `DELETE` sobre Doctor, que el trigger `trg_Doctor_Delete` (INSTEAD OF DELETE) cambia por una baja lógica | Recepcionista o Administrador: *Alta y baja de doctores* |
| Mostrar solo citas del médico (nombre completo; atendidas y pendientes por atender) | Vista `vw_AgendaDoctor` filtrada por `doctor` y estatus | Doctor: *Mi agenda* > *Citas atendidas y pendientes por atender* |
| Generar receta (por folio, solo el día de la cita, medicamentos dinámicos, la cita pasa a *Atendida*) | `sp_GenerarReceta` + un `INSERT` en `DetalleReceta` por medicamento (misma transacción); vistas `vw_RecetaMedica` y `vw_RecetaMedicamentos` | Doctor: *Mi agenda* > Generar receta |
| Ticket (lo emite la recepcionista o el administrador; suma servicios y medicamentos) | Función `fn_TotalVenta` (consulta de servicios y medicamentos de la venta) | Recepcionista o Administrador: *Tickets* > Emitir ticket |
| Recetas emitidas por el médico (nombre o cédula) | Vistas `vw_RecetaMedica` y `vw_RecetaMedicamentos` filtradas por nombre o cédula | Doctor: *Mis recetas* |
| Historial de citas de sus pacientes (bitácora) | Vista `vw_BitacoraCitasPaciente` filtrada por id o nombre | Doctor: *Mi agenda* > *Historial de citas de mis pacientes* |
| Historial de citas del paciente (id o nombre) | Vista `vw_HistorialCitasPaciente` filtrada por id o nombre | SSMS |
| Triggers INSERT, UPDATE y DELETE | `trg_Cita_Insert`, `trg_Cita_Update`, `trg_Doctor_Delete` | Llenan la bitácora en cada movimiento de una cita |
| Bitácora | `BitacoraEstatusCita` y `BitacoraHistorialCita` (`DENY UPDATE, DELETE` para que no se modifiquen) | Doctor: historial de sus pacientes |

En total: 6 vistas, 4 funciones, 4 procedimientos almacenados (`sp_PagarCita`, `sp_ActualizarEstatusCitas`, `sp_GenerarReceta`, `sp_AltaDoctor`) y 3 triggers. Los procedimientos usan transacción con `TRY...CATCH` y `THROW` con un código 5xxxx. La página muestra el mensaje y el código.

## 1. Crear la base y el Respaldo.bak

1. En SSMS, si ya existe `HospitalDB`, elimínala: clic derecho > **Eliminar** > marca **Cerrar conexiones existentes**.
2. Ejecuta con F5 `HospitalDB_completo.sql` y después `Datos.sql`.
3. Genera el respaldo: clic derecho en `HospitalDB` > **Tareas** > **Copia de seguridad...** > **Completa** > Destino **Disco** > quita la ruta > **Agregar...** > `C:\Respaldos\Respaldo.bak` > Aceptar. Copia `Respaldo.bak` a `Codigo SQL/`.

> **Corre `Datos.sql` el mismo día en que tomes las capturas.** Las citas de prueba se calculan con la fecha del día en que lo ejecutas: la de la receta es **hoy a las 08:00**. Si tomas las capturas otro día, borra la base y vuelve a correr `HospitalDB_completo.sql` y `Datos.sql`.

Si algún archivo marca error, copia el mensaje completo y el número de línea.

## 2. Correr la aplicación

Igual que en la segunda entrega:

```bash
cd "Codigo Pagina Web/app"
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
python app.py
```

Abre <http://127.0.0.1:5000>. Si no conecta, revisa `DB_SERVER`, `DB_USER` y `DB_PASSWORD` en `config.py`.

Todos los usuarios tienen la contraseña **Hospital2026!**

| Usuario | Perfil |
|---|---|
| `pac.ana.vazquez65` | Paciente (Ana Vázquez Sánchez) |
| `pac.maria.ruiz63` | Paciente (María Ruiz Morales) |
| `pac.emilio.juarez68` | Paciente (Emilio Juárez Castro) |
| `pac.roberto.jimenez62` | Paciente (Roberto Jiménez Ortiz) |
| `dr.gabriela.gomez22` | Doctora (Gabriela Gómez Juárez, Cardiología, 08:00 a 14:00) |
| `dr.ricardo.vargas27` | Doctor (Ricardo Vargas, Dermatología, 14:00 a 20:00) |
| `recep.claudia.ortiz2` | Recepcionista |
| `admin.miguel.rivera1` | Administrador |

## 3. Citas de prueba

`Datos.sql` agrega 6 citas. **Día B** es el primer día hábil a 7 días o más de cuando corres el script.

| Folio | Paciente | Doctor | Fecha | Estatus inicial | Para probar |
|---|---|---|---|---|---|
| CIT-000021 | Roberto Jiménez | Gabriela Gómez | día B 10:00 | Pagada | Validaciones de agendar (segunda entrega) |
| CIT-000022 | Ana Vázquez | Gabriela Gómez | **hoy 08:00** | Pagada | Generar receta |
| CIT-000023 | Carlos Herrera | Gabriela Gómez | ayer 09:00 | Pagada | Pasa sola a **No acudio** |
| CIT-000024 | María Ruiz | Ricardo Vargas | día B 15:00 | Sin pagar (pedida hace 1 hora) | Pagar cita; después, cancelación del doctor (100 %) |
| CIT-000025 | Fernanda Castillo | Isabel Martínez | día B 09:00 | Sin pagar (pedida hace 9 horas) | Pasa sola a **Cancelada falta de pago** |
| CIT-000026 | Emilio Juárez | Isabel Martínez | día B 10:00 | Pagada | Cancelación del paciente con más de 48 h (100 %) |

> El guion de validaciones de la segunda entrega sigue igual. La única diferencia es que ahora la inserción correcta da el folio **CIT-000027**.

## 4. Pruebas en SSMS

Para las capturas de código, puedes ejecutar esto después de `Datos.sql`:

```sql
USE HospitalDB;

-- Falta de pago (CIT-000025) y no acudió (CIT-000023)
EXEC dbo.sp_ActualizarEstatusCitas;
SELECT folio_cita, estatus FROM dbo.Cita WHERE folio_cita IN ('CIT-000023', 'CIT-000025');

-- Pagar (de pendiente por pagar a pendiente por atender). 33 = María Ruiz
EXEC dbo.sp_PagarCita 'CIT-000024', 'Tarjeta', 33;

-- Solo citas del médico (nombre completo; atendidas y pendientes por atender)
SELECT folio_cita, fecha_hora_inicio, paciente, estatus FROM dbo.vw_AgendaDoctor
WHERE doctor = 'Gabriela Gómez Juárez' AND estatus IN ('Atendida', 'Pagada pendiente por atender');

-- Recetas emitidas por el médico (nombre o cédula)
SELECT r.folio_receta, r.fecha_emision, r.nombre_paciente, r.diagnostico, m.nombre_medicamento,
       m.dosis + ', ' + m.frecuencia AS tratamiento, m.duracion, r.observaciones
FROM dbo.vw_RecetaMedica r LEFT JOIN dbo.vw_RecetaMedicamentos m ON m.folio_receta = r.folio_receta
WHERE r.nombre_doctor = 'Gabriela Gómez Juárez' OR r.cedula_profesional = 'Gabriela Gómez Juárez';

-- Historial de citas del paciente (id o nombre)
SELECT * FROM dbo.vw_HistorialCitasPaciente WHERE id_paciente = 1;
SELECT * FROM dbo.vw_HistorialCitasPaciente WHERE nombre_paciente = 'Roberto Jiménez Ortiz';

-- Historial de citas de sus pacientes: bitácora (id o nombre)
SELECT * FROM dbo.vw_BitacoraCitasPaciente WHERE id_paciente = 1;

-- Ticket de la venta 1: total con la función fn_TotalVenta
SELECT id_venta, ISNULL(nombre_comprador, 'Público en general') AS comprador, dbo.fn_TotalVenta(id_venta) AS total
FROM dbo.Venta WHERE id_venta = 1;

-- Baja de doctor con citas pendientes: el trigger trg_Doctor_Delete la rechaza (50061)
DELETE FROM dbo.Doctor WHERE cedula_profesional = '31398696';
-- Baja correcta: el doctor queda inactivo (activo = 0), no se borra
-- (usa la cédula de un doctor con 0 citas pendientes en la pantalla Alta y baja de doctores)

-- Movimientos que registraron los triggers
SELECT * FROM dbo.BitacoraEstatusCita ORDER BY id_bitacora DESC;
```

### Cancelación con 50 % y 0 %

Una cita no se puede agendar con menos de 48 horas, así que para probar estos casos se acerca la fecha de una cita pagada. El `UPDATE` solo cambia la fecha: el trigger registra únicamente los cambios de estatus.

```sql
-- CIT-000021 (Roberto, pagada) a 30 horas de ahora: al cancelar como paciente, 50 %
UPDATE dbo.Cita SET fecha_hora_inicio = DATEADD(hh, DATEDIFF(hh, 0, GETDATE()) + 30, 0)
WHERE folio_cita = 'CIT-000021';
```

Después entra como `pac.roberto.jimenez62` y cancela CIT-000021. Para el 0 %, haz lo mismo con `+ 10` en vez de `+ 30` sobre otra cita pagada (por ejemplo, la CIT-000027 que creas en el guion de validaciones, después de pagarla como Roberto Reyes, `pac.roberto.reyes64`).

Hazlo **después** del guion de validaciones de la segunda entrega, porque ese guion usa CIT-000021.
