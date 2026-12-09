# Capturas de pantalla (o un video corto)

Toma las capturas el mismo día en que corriste `Datos.sql`. Los usuarios y la contraseña están en el LEEME.
Nombra cada archivo con su número (por ejemplo `07_receta_generada.png`).

## Paciente
1. `pac.maria.ruiz63` > *Mis citas*: CIT-000024 con el botón **Pagar** y la hora límite de pago.
2. Diálogo de pago y la cita ya como *Pagada pendiente por atender*.
3. `pac.emilio.juarez68` > cancelar CIT-000026: mensaje de devolución del **100 %**.
4. (Opcional) Las cancelaciones con 50 % y 0 % (ver LEEME, sección 4).

## Médico
5. `dr.gabriela.gomez22` > *Mi agenda*: CIT-000022 (hoy) con el botón **Generar receta**, y CIT-000023 ya como *No acudio*.
6. Formulario de la receta con 2 o 3 medicamentos (botón *Agregar medicamento*).
7. Receta generada: número de receta, fecha, paciente, edad, médico, cédula, diagnóstico, medicamentos, tratamiento, duración y observaciones. La cita queda como *Atendida*.
8. *Citas atendidas y pendientes por atender* (vista vw_AgendaDoctor).
9. *Historial de citas de mis pacientes*: bitácora de un paciente.
10. *Mis recetas*: recetas emitidas por el médico.
11. `dr.ricardo.vargas27` > cancelar CIT-000024 (ya pagada): devolución del **100 %** por cancelación del doctor.

## Recepcionista (o administrador)
12. `recep.claudia.ortiz2` > *Alta y baja de doctores*: alta de un doctor nuevo.
13. Baja de la Dra. Gabriela Gómez rechazada porque tiene citas pendientes (código 50061).
14. Baja correcta de un doctor sin citas pendientes: queda como *Dado de baja* y ya no aparece para agendar.
15. *Tickets* > **Emitir ticket**: servicios, medicamentos y total a pagar.

## SSMS
16. Resultado de cada consulta de la sección 4 del LEEME, y `SELECT * FROM dbo.BitacoraEstatusCita` con los movimientos que registraron los triggers.
