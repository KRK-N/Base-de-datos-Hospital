/* =====================================================================
   Sistema Gestor de Citas, Farmacia y Servicios Hospitalarios
   Script de DATOS DE PRUEBA
   1. Ejecutar antes HospitalDB_completo.sql
   2. Ejecutar este script completo (F5)
   3. Generar el respaldo desde SSMS: clic derecho en HospitalDB >
      Tareas > Copia de seguridad... > Tipo: Completa > Destino: Disco
      (archivo Respaldo.bak)
   Las citas pasadas tienen fechas fijas (septiembre-octubre 2026). Las citas
   pendientes se calculan a partir de la fecha en que se ejecuta el script,
   para que siempre queden en el futuro.
   Contraseña de todos los usuarios de prueba: Hospital2026!
   (se guarda su hash SHA-256, el mismo que calcula la aplicación)
   Todos los inserts van en una transacción: si alguno falla, el BEGIN CATCH
   la deshace completa y muestra el error.
   Mientras se cargan los datos se desactivan los triggers de la bitácora,
   porque aquí los movimientos se insertan con sus fechas originales.
   ===================================================================== */
USE HospitalDB;
GO
SET NOCOUNT ON;

-- Se apagan los triggers de la bitácora mientras se cargan los datos
DISABLE TRIGGER dbo.trg_Cita_Insert ON dbo.Cita;
DISABLE TRIGGER dbo.trg_Cita_Update ON dbo.Cita;

BEGIN TRY
BEGIN TRANSACTION;

DECLARE @hash VARCHAR(255);
SET @hash = '7AB32FA93AEA737C417A62F2AE641EE4F8A8B98148DAF373CB134F388FA366DB';  -- SHA-256 de Hospital2026!

-- Los registros se insertan uno por uno y en orden, para que la columna
-- IDENTITY les asigne los mismos números (1, 2, 3, ...) que usan las llaves foráneas.

-- Datos mínimos: 10 registros por tabla. Algunas tablas necesitan más porque
-- cada registro de otra tabla depende de uno propio (ver conteo al final).

-- Rol (5 perfiles del sistema: es un catálogo, por eso tiene menos de 10 registros)
INSERT INTO dbo.Rol (nombre) VALUES (N'Administrador');
INSERT INTO dbo.Rol (nombre) VALUES (N'Recepcionista');
INSERT INTO dbo.Rol (nombre) VALUES (N'Doctor');
INSERT INTO dbo.Rol (nombre) VALUES (N'Paciente');
INSERT INTO dbo.Rol (nombre) VALUES (N'Cajero');

-- Usuario: 1 administrador, 10 recepcionistas, 10 cajeros, 10 doctores y 10 pacientes
-- (cada doctor, paciente, recepcionista y cajero necesita su propio usuario)
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Miguel', N'Rivera', N'Pérez', N'RIPM801111HDFVRG00', N'Masculino', N'1980-11-11', N'Av. Politécnico Nacional 650, Col. Narvarte, CDMX', N'admin.miguel.rivera1@hospital.mx', N'5563520811', N'admin.miguel.rivera1', @hash, 1, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Claudia', N'Ortiz', N'Velázquez', N'OIVC900510MDFRLL00', N'Femenino', N'1990-05-10', N'Calle Zaragoza 88, Col. Tlatelolco, CDMX', N'recep.claudia.ortiz2@hospital.mx', N'5550555580', N'recep.claudia.ortiz2', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Carlos', N'Torres', N'Méndez', N'TOMC010406HDFRNR00', N'Masculino', N'2001-04-06', N'Calle Allende 872, Col. Tlatelolco, CDMX', N'recep.carlos.torres3@hospital.mx', N'5539457980', N'recep.carlos.torres3', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Lucía', N'Rivera', N'Castillo', N'RICL900812MDFVSC00', N'Femenino', N'1990-08-12', N'Calle Allende 638, Col. Del Valle, CDMX', N'recep.lucia.rivera4@hospital.mx', N'5535696733', N'recep.lucia.rivera4', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Luis', N'Mendoza', N'Juárez', N'MEJL930904HDFNRS00', N'Masculino', N'1993-09-04', N'Av. Reforma 790, Col. Industrial, CDMX', N'recep.luis.mendoza5@hospital.mx', N'5561780955', N'recep.luis.mendoza5', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Paola', N'Pérez', N'Gómez', N'PEGP931003MDFRML00', N'Femenino', N'1993-10-03', N'Calle Morelos 832, Col. Industrial, CDMX', N'recep.paola.perez6@hospital.mx', N'5519159961', N'recep.paola.perez6', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Óscar', N'Reyes', N'Vázquez', N'REVO860210HDFYZS00', N'Masculino', N'1986-02-10', N'Calle Zaragoza 655, Col. Del Valle, CDMX', N'recep.oscar.reyes7@hospital.mx', N'5582200537', N'recep.oscar.reyes7', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'María', N'Guzmán', N'Sánchez', N'GUSM890615MDFZNR00', N'Femenino', N'1989-06-15', N'Av. Insurgentes Sur 142, Col. Lindavista, CDMX', N'recep.maria.guzman8@hospital.mx', N'5510711837', N'recep.maria.guzman8', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Roberto', N'Moreno', N'Ramos', N'MORR940913HDFRMB00', N'Masculino', N'1994-09-13', N'Calle Juárez 483, Col. Roma Norte, CDMX', N'recep.roberto.moreno9@hospital.mx', N'5561057008', N'recep.roberto.moreno9', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Isabel', N'Gómez', N'Juárez', N'GOJI930420MDFMRS00', N'Femenino', N'1993-04-20', N'Av. Insurgentes Sur 502, Col. Coyoacán, CDMX', N'recep.isabel.gomez10@hospital.mx', N'5595798544', N'recep.isabel.gomez10', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Pablo', N'Castro', N'Cruz', N'CACP910624HDFSRB00', N'Masculino', N'1991-06-24', N'Calle Hidalgo 108, Col. Del Valle, CDMX', N'recep.pablo.castro11@hospital.mx', N'5551906631', N'recep.pablo.castro11', @hash, 2, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Óscar', N'Méndez', N'Ramírez', N'MERO930824HDFNMS00', N'Masculino', N'1993-08-24', N'Av. Juan de Dios Bátiz 267, Col. Industrial, CDMX', N'caja.oscar.mendez12@hospital.mx', N'5546329059', N'caja.oscar.mendez12', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Daniela', N'Jiménez', N'Vargas', N'JIVD010727MDFMRN00', N'Femenino', N'2001-07-27', N'Av. Revolución 898, Col. Lindavista, CDMX', N'caja.daniela.jimenez13@hospital.mx', N'5536493558', N'caja.daniela.jimenez13', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Raúl', N'Ramírez', N'Gutiérrez', N'RAGR900313HDFMTL00', N'Masculino', N'1990-03-13', N'Calle Zaragoza 320, Col. Roma Norte, CDMX', N'caja.raul.ramirez14@hospital.mx', N'5544589215', N'caja.raul.ramirez14', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Daniela', N'Guzmán', N'Morales', N'GUMD970522MDFZRN00', N'Femenino', N'1997-05-22', N'Av. Reforma 851, Col. Coyoacán, CDMX', N'caja.daniela.guzman15@hospital.mx', N'5535818722', N'caja.daniela.guzman15', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Miguel', N'Rodríguez', N'Reyes', N'RORM930703HDFDYG00', N'Masculino', N'1993-07-03', N'Av. Insurgentes Sur 487, Col. Lindavista, CDMX', N'caja.miguel.rodriguez16@hospital.mx', N'5528683262', N'caja.miguel.rodriguez16', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'María', N'Romero', N'Guzmán', N'ROGM910519MDFMZR00', N'Femenino', N'1991-05-19', N'Av. Reforma 554, Col. Industrial, CDMX', N'caja.maria.romero17@hospital.mx', N'5526733299', N'caja.maria.romero17', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Carlos', N'Medina', N'Álvarez', N'MEAC930227HDFDLR00', N'Masculino', N'1993-02-27', N'Calle Hidalgo 948, Col. Industrial, CDMX', N'caja.carlos.medina18@hospital.mx', N'5581236304', N'caja.carlos.medina18', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Paola', N'Mendoza', N'Morales', N'MEMP890220MDFNRL00', N'Femenino', N'1989-02-20', N'Av. Juan de Dios Bátiz 681, Col. Tlatelolco, CDMX', N'caja.paola.mendoza19@hospital.mx', N'5566023489', N'caja.paola.mendoza19', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Sergio', N'Ramírez', N'López', N'RALS900119HDFMPR00', N'Masculino', N'1990-01-19', N'Calle Juárez 961, Col. Tlatelolco, CDMX', N'caja.sergio.ramirez20@hospital.mx', N'5536749202', N'caja.sergio.ramirez20', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Claudia', N'Gutiérrez', N'Rodríguez', N'GURC910807MDFTDL00', N'Femenino', N'1991-08-07', N'Calle Hidalgo 84, Col. Tlatelolco, CDMX', N'caja.claudia.gutierrez21@hospital.mx', N'5535838000', N'caja.claudia.gutierrez21', @hash, 5, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Gabriela', N'Gómez', N'Juárez', N'GOJG830326MDFMRB00', N'Femenino', N'1983-03-26', N'Av. Revolución 141, Col. Portales, CDMX', N'dr.gabriela.gomez22@hospital.mx', N'5520422076', N'dr.gabriela.gomez22', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Ricardo', N'Vargas', N'Guzmán', N'VAGR710503HDFRZC00', N'Masculino', N'1971-05-03', N'Av. Reforma 51, Col. Industrial, CDMX', N'dr.ricardo.vargas27@hospital.mx', N'5529068595', N'dr.ricardo.vargas27', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Isabel', N'Martínez', N'Aguilar', N'MAAI880314MDFRGS00', N'Femenino', N'1988-03-14', N'Av. Revolución 218, Col. Portales, CDMX', N'dr.isabel.martinez32@hospital.mx', N'5595044732', N'dr.isabel.martinez32', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Daniel', N'Martínez', N'Ramírez', N'MARD800622HDFRMN00', N'Masculino', N'1980-06-22', N'Calle Zaragoza 103, Col. Tlatelolco, CDMX', N'dr.daniel.martinez37@hospital.mx', N'5587595607', N'dr.daniel.martinez37', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Diana', N'Hernández', N'Ramos', N'HERD860705MDFRMN00', N'Femenino', N'1986-07-05', N'Av. Insurgentes Sur 110, Col. Del Valle, CDMX', N'dr.diana.hernandez38@hospital.mx', N'5580016536', N'dr.diana.hernandez38', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Sergio', N'Castillo', N'Romero', N'CARS800711HDFSMR00', N'Masculino', N'1980-07-11', N'Calle Allende 999, Col. Lindavista, CDMX', N'dr.sergio.castillo43@hospital.mx', N'5583758724', N'dr.sergio.castillo43', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Verónica', N'Chávez', N'Gutiérrez', N'CAGV820208MDFHTR00', N'Femenino', N'1982-02-08', N'Calle Allende 211, Col. Lindavista, CDMX', N'dr.veronica.chavez48@hospital.mx', N'5553735064', N'dr.veronica.chavez48', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Eduardo', N'Velázquez', N'Vázquez', N'VEVE680105HDFLZD00', N'Masculino', N'1968-01-05', N'Calle Zaragoza 260, Col. Tlatelolco, CDMX', N'dr.eduardo.velazquez53@hospital.mx', N'5526238897', N'dr.eduardo.velazquez53', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Ana', N'Rivera', N'González', N'RIGA661227MDFVNN00', N'Femenino', N'1966-12-27', N'Av. Revolución 152, Col. Industrial, CDMX', N'dr.ana.rivera54@hospital.mx', N'5562552686', N'dr.ana.rivera54', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Alejandro', N'García', N'Mendoza', N'GAMA650203HDFRNL00', N'Masculino', N'1965-02-03', N'Calle Morelos 665, Col. Roma Norte, CDMX', N'dr.alejandro.garcia59@hospital.mx', N'5535095765', N'dr.alejandro.garcia59', @hash, 3, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Roberto', N'Jiménez', N'Ortiz', N'JIOR840628HDFMRB00', N'Masculino', N'1984-06-28', N'Calle Juárez 676, Col. Coyoacán, CDMX', N'pac.roberto.jimenez62@correo.com', N'5564789558', N'pac.roberto.jimenez62', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'María', N'Ruiz', N'Morales', N'RUMM570423MDFZRR00', N'Femenino', N'1957-04-23', N'Calle Hidalgo 653, Col. Industrial, CDMX', N'pac.maria.ruiz63@correo.com', N'5589653956', N'pac.maria.ruiz63', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Roberto', N'Reyes', N'Herrera', N'REHR920306HDFYRB00', N'Masculino', N'1992-03-06', N'Av. Reforma 695, Col. Roma Norte, CDMX', N'pac.roberto.reyes64@correo.com', N'5572415652', N'pac.roberto.reyes64', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Ana', N'Vázquez', N'Sánchez', N'VASA680811MDFZNN00', N'Femenino', N'1968-08-11', N'Av. Revolución 674, Col. Roma Norte, CDMX', N'pac.ana.vazquez65@correo.com', N'5542344311', N'pac.ana.vazquez65', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Carlos', N'Herrera', N'Gutiérrez', N'HEGC571123HDFRTR00', N'Masculino', N'1957-11-23', N'Calle Juárez 394, Col. Coyoacán, CDMX', N'pac.carlos.herrera66@correo.com', N'5592809658', N'pac.carlos.herrera66', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Fernanda', N'Castillo', N'Juárez', N'CAJF840718MDFSRR00', N'Femenino', N'1984-07-18', N'Av. Revolución 666, Col. Lindavista, CDMX', N'pac.fernanda.castillo67@correo.com', N'5576308336', N'pac.fernanda.castillo67', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Emilio', N'Juárez', N'Castro', N'JUCE800517HDFRSM00', N'Masculino', N'1980-05-17', N'Av. Insurgentes Sur 113, Col. Del Valle, CDMX', N'pac.emilio.juarez68@correo.com', N'5511394181', N'pac.emilio.juarez68', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Patricia', N'Castro', N'Díaz', N'CADP720724MDFSZT00', N'Femenino', N'1972-07-24', N'Calle Allende 587, Col. Industrial, CDMX', N'pac.patricia.castro69@correo.com', N'5594652472', N'pac.patricia.castro69', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Luis', N'Vázquez', N'Mendoza', N'VAML810919HDFZNS00', N'Masculino', N'1981-09-19', N'Av. Politécnico Nacional 85, Col. Coyoacán, CDMX', N'pac.luis.vazquez70@correo.com', N'5569596087', N'pac.luis.vazquez70', @hash, 4, 1, N'2026-08-01T09:00:00');
INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion, correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro) VALUES (N'Lucía', N'Pérez', N'Juárez', N'PEJL891119MDFRRC00', N'Femenino', N'1989-11-19', N'Calle Hidalgo 550, Col. Industrial, CDMX', N'pac.lucia.perez71@correo.com', N'5590290934', N'pac.lucia.perez71', @hash, 4, 1, N'2026-08-01T09:00:00');

-- Especialidad (10)
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Cardiología', N'Diagnóstico y tratamiento de enfermedades del corazón.', 950.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Dermatología', N'Atención de enfermedades de la piel, pelo y uñas.', 750.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Ginecología', N'Salud del aparato reproductor femenino.', 800.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Medicina General', N'Consulta de primer contacto.', 450.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Nefrología', N'Enfermedades del riñón.', 900.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Nutriología', N'Planes de alimentación y control de peso.', 600.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Oftalmología', N'Enfermedades de los ojos y la visión.', 700.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Oncología', N'Diagnóstico y tratamiento del cáncer.', 1200.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Ortopedia', N'Lesiones de huesos, músculos y articulaciones.', 850.00, 1);
INSERT INTO dbo.Especialidad (nombre, descripcion, costo_consulta, activa) VALUES (N'Pediatría', N'Atención médica de niñas, niños y adolescentes.', 650.00, 1);

-- Consultorio (uno por doctor)
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-101', N'Piso 1, ala A', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-102', N'Piso 1, ala B', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-103', N'Piso 1, ala A', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-104', N'Piso 1, ala B', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-105', N'Piso 1, ala A', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-106', N'Piso 1, ala B', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-107', N'Piso 1, ala A', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-108', N'Piso 1, ala B', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-109', N'Piso 1, ala A', 1);
INSERT INTO dbo.Consultorio (numero, ubicacion, activo) VALUES (N'C-110', N'Piso 1, ala B', 1);

-- Paciente (usuarios 32 a 41)
INSERT INTO dbo.Paciente (id_usuario) VALUES (32);
INSERT INTO dbo.Paciente (id_usuario) VALUES (33);
INSERT INTO dbo.Paciente (id_usuario) VALUES (34);
INSERT INTO dbo.Paciente (id_usuario) VALUES (35);
INSERT INTO dbo.Paciente (id_usuario) VALUES (36);
INSERT INTO dbo.Paciente (id_usuario) VALUES (37);
INSERT INTO dbo.Paciente (id_usuario) VALUES (38);
INSERT INTO dbo.Paciente (id_usuario) VALUES (39);
INSERT INTO dbo.Paciente (id_usuario) VALUES (40);
INSERT INTO dbo.Paciente (id_usuario) VALUES (41);

-- Doctor: uno por especialidad; turno matutino 8 a 14 o vespertino 14 a 20
INSERT INTO dbo.Doctor (cedula_profesional, id_usuario, id_especialidad, id_consultorio, hora_inicio_jornada, hora_fin_jornada) VALUES
    (N'31398696', 22, 1, 1, 8, 14),
    (N'43834753', 23, 2, 2, 14, 20),
    (N'91599070', 24, 3, 3, 8, 14),
    (N'97543298', 25, 4, 4, 14, 20),
    (N'83849588', 26, 5, 5, 8, 14),
    (N'82199986', 27, 6, 6, 14, 20),
    (N'33371047', 28, 7, 7, 8, 14),
    (N'61506878', 29, 8, 8, 14, 20),
    (N'54276696', 30, 9, 9, 8, 14),
    (N'93827464', 31, 10, 10, 14, 20);

-- Recepcionista y Cajero
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (2);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (3);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (4);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (5);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (6);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (7);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (8);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (9);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (10);
INSERT INTO dbo.Recepcionista (id_usuario) VALUES (11);

INSERT INTO dbo.Cajero (id_usuario) VALUES (12);
INSERT INTO dbo.Cajero (id_usuario) VALUES (13);
INSERT INTO dbo.Cajero (id_usuario) VALUES (14);
INSERT INTO dbo.Cajero (id_usuario) VALUES (15);
INSERT INTO dbo.Cajero (id_usuario) VALUES (16);
INSERT INTO dbo.Cajero (id_usuario) VALUES (17);
INSERT INTO dbo.Cajero (id_usuario) VALUES (18);
INSERT INTO dbo.Cajero (id_usuario) VALUES (19);
INSERT INTO dbo.Cajero (id_usuario) VALUES (20);
INSERT INTO dbo.Cajero (id_usuario) VALUES (21);

-- HistorialMedico (uno por paciente)
INSERT INTO dbo.HistorialMedico (id_paciente, tipo_sangre, alergias, padecimientos_previos, peso, estatura) VALUES
    (1, N'O+', N'Penicilina', N'Hipertensión', 60.20, 1.59),
    (2, N'A+', NULL, NULL, 58.40, 1.59),
    (3, N'B+', N'Ninguna conocida', N'Asma infantil', 78.40, 1.70),
    (4, N'O-', N'Sulfas', N'Diabetes tipo 2', 74.60, 1.69),
    (5, N'AB+', NULL, NULL, 57.80, 1.50),
    (6, N'A-', N'Polen', N'Migraña', 89.60, 1.83),
    (7, N'O+', N'Ninguna conocida', NULL, 50.00, 1.50),
    (8, N'B-', N'Mariscos', N'Gastritis', 59.80, 1.61),
    (9, N'O+', NULL, N'Hipotiroidismo', 70.30, 1.59),
    (10, N'A+', N'Ácaros', NULL, 55.00, 1.58);

-- DiaFestivo (Ley Federal del Trabajo, art. 74)
INSERT INTO dbo.DiaFestivo (fecha, descripcion) VALUES
    (N'2026-09-16', N'Día de la Independencia'),
    (N'2026-11-16', N'Día de la Revolución'),
    (N'2026-12-25', N'Navidad'),
    (N'2027-01-01', N'Año Nuevo'),
    (N'2027-02-01', N'Día de la Constitución'),
    (N'2027-03-15', N'Natalicio de Benito Juárez'),
    (N'2027-05-01', N'Día del Trabajo'),
    (N'2027-09-16', N'Día de la Independencia'),
    (N'2027-11-15', N'Día de la Revolución'),
    (N'2027-12-25', N'Navidad');

-- Medicamento y Servicio
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Paracetamol 500 mg', N'Caja con 10 tabletas.', 45.00, 97, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Ibuprofeno 400 mg', N'Caja con 10 tabletas.', 60.00, 133, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Amoxicilina 500 mg', N'Caja con 12 cápsulas.', 120.00, 76, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Omeprazol 20 mg', N'Caja con 14 cápsulas.', 85.00, 29, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Losartán 50 mg', N'Caja con 30 tabletas.', 150.00, 149, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Metformina 850 mg', N'Caja con 30 tabletas.', 95.00, 60, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Naproxeno 250 mg', N'Caja con 20 tabletas.', 70.00, 76, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Salbutamol inhalador', N'Inhalador de 200 dosis.', 180.00, 129, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Clindamicina gel 1 %', N'Tubo de 30 g.', 210.00, 92, 1);
INSERT INTO dbo.Medicamento (nombre, descripcion, precio, existencias, activo) VALUES (N'Diclofenaco gel', N'Tubo de 50 g.', 110.00, 54, 1);

INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Inyección', N'Aplicación de medicamento intramuscular o intravenoso.', 80.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Vacuna', N'Aplicación de vacuna (el biológico se cobra aparte).', 150.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Curación', N'Limpieza y curación de heridas.', 200.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Estudio de sangre', N'Biometría hemática completa.', 350.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Electrocardiograma', N'Estudio del ritmo cardiaco.', 450.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Rayos X', N'Radiografía simple de una región.', 500.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Ultrasonido', N'Ultrasonido de una región.', 700.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Nebulización', N'Sesión de nebulización.', 120.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Toma de presión', N'Medición de presión arterial.', 50.00, 1);
INSERT INTO dbo.Servicio (nombre, descripcion, precio, activo) VALUES (N'Retiro de puntos', N'Retiro de puntos de sutura.', 180.00, 1);

/* ---------------- Citas pasadas (fechas fijas) ----------------
   10 atendidas (pagadas y con receta) y 10 canceladas sin pago, así que su
   monto devuelto es 0; la política queda registrada en la bitácora. */
INSERT INTO dbo.Cita (folio_cita, id_paciente, cedula_profesional, fecha_solicitud, fecha_hora_inicio, estatus) VALUES
    (N'CIT-000001', 1, N'31398696', N'2026-08-27T10:00:00', N'2026-09-01T09:00:00', N'Atendida'),
    (N'CIT-000002', 2, N'43834753', N'2026-08-28T10:00:00', N'2026-09-02T16:00:00', N'Atendida'),
    (N'CIT-000003', 3, N'91599070', N'2026-08-29T10:00:00', N'2026-09-03T11:00:00', N'Atendida'),
    (N'CIT-000004', 4, N'97543298', N'2026-08-30T10:00:00', N'2026-09-04T15:00:00', N'Atendida'),
    (N'CIT-000005', 5, N'83849588', N'2026-09-02T10:00:00', N'2026-09-07T10:00:00', N'Atendida'),
    (N'CIT-000006', 6, N'82199986', N'2026-09-03T10:00:00', N'2026-09-08T17:00:00', N'Atendida'),
    (N'CIT-000007', 7, N'33371047', N'2026-09-04T10:00:00', N'2026-09-09T09:00:00', N'Atendida'),
    (N'CIT-000008', 8, N'61506878', N'2026-09-05T10:00:00', N'2026-09-10T16:00:00', N'Atendida'),
    (N'CIT-000009', 9, N'54276696', N'2026-09-06T10:00:00', N'2026-09-11T11:00:00', N'Atendida'),
    (N'CIT-000010', 10, N'93827464', N'2026-09-09T10:00:00', N'2026-09-14T15:00:00', N'Atendida'),
    (N'CIT-000011', 4, N'31398696', N'2026-09-17T10:00:00', N'2026-09-22T10:00:00', N'Cancelada paciente'),
    (N'CIT-000012', 5, N'43834753', N'2026-09-18T10:00:00', N'2026-09-23T16:00:00', N'Cancelada paciente'),
    (N'CIT-000013', 6, N'91599070', N'2026-09-19T10:00:00', N'2026-09-24T11:00:00', N'Cancelada paciente'),
    (N'CIT-000014', 7, N'97543298', N'2026-09-20T10:00:00', N'2026-09-25T16:00:00', N'Cancelada paciente'),
    (N'CIT-000015', 8, N'83849588', N'2026-09-23T10:00:00', N'2026-09-28T10:00:00', N'Cancelada doctor'),
    (N'CIT-000016', 9, N'82199986', N'2026-09-24T10:00:00', N'2026-09-29T16:00:00', N'Cancelada doctor'),
    (N'CIT-000017', 10, N'33371047', N'2026-09-25T10:00:00', N'2026-09-30T11:00:00', N'Cancelada doctor'),
    (N'CIT-000018', 2, N'61506878', N'2026-09-26T10:00:00', N'2026-10-01T16:00:00', N'Cancelada falta de pago'),
    (N'CIT-000019', 3, N'54276696', N'2026-09-27T10:00:00', N'2026-10-02T10:00:00', N'Cancelada falta de pago'),
    (N'CIT-000020', 1, N'93827464', N'2026-09-30T10:00:00', N'2026-10-05T16:00:00', N'Cancelada falta de pago');

-- PagoCita (las 10 citas atendidas), CancelacionCita, Receta y DetalleReceta
INSERT INTO dbo.PagoCita (folio_cita, metodo_pago, estatus_pago, referencia_pago, fecha_pago, fecha_confirmacion) VALUES
    (N'CIT-000001', N'Efectivo', N'Pagado', N'REF881649896', N'2026-08-27T12:00:00', N'2026-08-27T13:00:00'),
    (N'CIT-000002', N'Efectivo', N'Pagado', N'REF988349421', N'2026-08-28T12:00:00', N'2026-08-28T13:00:00'),
    (N'CIT-000003', N'Efectivo', N'Pagado', N'REF382681679', N'2026-08-29T12:00:00', N'2026-08-29T13:00:00'),
    (N'CIT-000004', N'Tarjeta', N'Pagado', N'REF890002668', N'2026-08-30T12:00:00', N'2026-08-30T13:00:00'),
    (N'CIT-000005', N'Efectivo', N'Pagado', N'REF752220496', N'2026-09-02T12:00:00', N'2026-09-02T13:00:00'),
    (N'CIT-000006', N'Efectivo', N'Pagado', N'REF541580884', N'2026-09-03T12:00:00', N'2026-09-03T13:00:00'),
    (N'CIT-000007', N'Efectivo', N'Pagado', N'REF875279348', N'2026-09-04T12:00:00', N'2026-09-04T13:00:00'),
    (N'CIT-000008', N'Tarjeta', N'Pagado', N'REF797661788', N'2026-09-05T12:00:00', N'2026-09-05T13:00:00'),
    (N'CIT-000009', N'Transferencia', N'Pagado', N'REF503840266', N'2026-09-06T12:00:00', N'2026-09-06T13:00:00'),
    (N'CIT-000010', N'Efectivo', N'Pagado', N'REF581646456', N'2026-09-09T12:00:00', N'2026-09-09T13:00:00');

INSERT INTO dbo.CancelacionCita (folio_cita, tipo_cancelacion, aplica_politica, motivo, fecha_cancelacion, monto_devuelto) VALUES
    (N'CIT-000011', N'Paciente', 1, N'Viaje de trabajo.', N'2026-09-19T15:00:00', 0.00),
    (N'CIT-000012', N'Paciente', 1, N'Cambio de horario laboral.', N'2026-09-22T04:00:00', 0.00),
    (N'CIT-000013', N'Paciente', 1, N'Enfermedad de un familiar.', N'2026-09-24T07:00:00', 0.00),
    (N'CIT-000014', N'Paciente', 1, N'Ya no requiere la consulta.', N'2026-09-23T10:00:00', 0.00),
    (N'CIT-000015', N'Doctor', 0, N'Congreso médico.', N'2026-09-26T03:00:00', 0.00),
    (N'CIT-000016', N'Doctor', 0, N'Incapacidad del doctor.', N'2026-09-28T14:00:00', 0.00),
    (N'CIT-000017', N'Doctor', 0, N'Urgencia quirúrgica.', N'2026-09-29T01:00:00', 0.00),
    (N'CIT-000018', N'Falta de pago', 0, N'No se registró el pago en 8 horas.', N'2026-09-26T18:00:00', 0.00),
    (N'CIT-000019', N'Falta de pago', 0, N'No se registró el pago en 8 horas.', N'2026-09-27T18:00:00', 0.00),
    (N'CIT-000020', N'Falta de pago', 0, N'No se registró el pago en 8 horas.', N'2026-09-30T18:00:00', 0.00);

INSERT INTO dbo.Receta (folio_receta, folio_cita, fecha_emision, diagnostico, observaciones) VALUES
    (N'REC-000001', N'CIT-000001', N'2026-09-01T09:50:00', N'Hipertensión arterial sistémica controlada.', N'Dieta baja en sodio y caminar 30 minutos diarios. Control en un mes.'),
    (N'REC-000002', N'CIT-000002', N'2026-09-02T16:50:00', N'Acné vulgar moderado.', N'Evitar manipular lesiones. Revisión en 3 semanas.'),
    (N'REC-000003', N'CIT-000003', N'2026-09-03T11:50:00', N'Control prenatal, embarazo de 12 semanas.', N'Ultrasonido en la semana 20.'),
    (N'REC-000004', N'CIT-000004', N'2026-09-04T15:50:00', N'Infección de vías respiratorias altas.', N'Abundantes líquidos y reposo relativo.'),
    (N'REC-000005', N'CIT-000005', N'2026-09-07T10:50:00', N'Enfermedad renal crónica estadio 2.', N'Estudios de función renal en un mes.'),
    (N'REC-000006', N'CIT-000006', N'2026-09-08T17:50:00', N'Paciente sano, control de peso.', N'Mantener alimentación balanceada y actividad física. Sin medicamentos.'),
    (N'REC-000007', N'CIT-000007', N'2026-09-09T09:50:00', N'Síndrome de ojo seco y conjuntivitis bacteriana.', N'Evitar pantallas por periodos largos.'),
    (N'REC-000008', N'CIT-000008', N'2026-09-10T16:50:00', N'Náusea secundaria a tratamiento oncológico.', N'Hidratación constante. Acudir a urgencias si hay fiebre.'),
    (N'REC-000009', N'CIT-000009', N'2026-09-11T11:50:00', N'Esguince de tobillo grado I.', N'Reposo, hielo local y elevar el pie.'),
    (N'REC-000010', N'CIT-000010', N'2026-09-14T15:50:00', N'Faringoamigdalitis bacteriana.', N'Completar el tratamiento aunque desaparezcan los síntomas.');

-- DetalleReceta: un medicamento por receta (la REC-000001 tiene dos y la REC-000006 ninguno)
INSERT INTO dbo.DetalleReceta (folio_cita, id_paciente, nombre_medicamento, dosis, frecuencia, duracion, indicaciones) VALUES
    (N'CIT-000001', 1, N'Losartán 50 mg', N'1 tableta', N'Cada 24 horas', N'30 días', N'Tomar por la mañana.'),
    (N'CIT-000001', 1, N'Ácido acetilsalicílico 100 mg', N'1 tableta', N'Cada 24 horas', N'30 días', N'Tomar después de la comida.'),
    (N'CIT-000002', 2, N'Clindamicina gel 1 %', N'Capa delgada', N'Cada 12 horas', N'21 días', N'Aplicar sobre piel limpia.'),
    (N'CIT-000003', 3, N'Ácido fólico 5 mg', N'1 tableta', N'Cada 24 horas', N'90 días', NULL),
    (N'CIT-000004', 4, N'Paracetamol 500 mg', N'1 tableta', N'Cada 8 horas', N'3 días', N'Solo si hay fiebre o dolor.'),
    (N'CIT-000005', 5, N'Furosemida 40 mg', N'1 tableta', N'Cada 24 horas', N'15 días', N'Vigilar presión arterial.'),
    (N'CIT-000007', 7, N'Lágrimas artificiales', N'1 gota en cada ojo', N'Cada 6 horas', N'30 días', NULL),
    (N'CIT-000008', 8, N'Ondansetrón 8 mg', N'1 tableta', N'Cada 12 horas', N'5 días', N'Tomar 30 minutos antes de comer.'),
    (N'CIT-000009', 9, N'Naproxeno 250 mg', N'1 tableta', N'Cada 12 horas', N'7 días', N'Tomar con alimentos.'),
    (N'CIT-000010', 10, N'Amoxicilina 250 mg/5 ml', N'5 ml', N'Cada 8 horas', N'7 días', N'Agitar antes de usar.');

/* ---------------- Citas relativas a hoy ----------------
   CIT-000021 sirve para probar las validaciones de agendar (mismo doctor y misma hora).
   Las citas 22 a 26 sirven para las pruebas de la tercera entrega (ver LEEME).
   @b = primer día hábil (lunes a viernes, no festivo) a 7 días o más de hoy.
   DATEADD(dd, 0, DATEDIFF(dd, 0, fecha)) quita la hora de la fecha.
   Se revisa dos veces por si un festivo queda junto a un fin de semana.
   (1900-01-01 fue lunes: residuo 5 = sábado, 6 = domingo) */
DECLARE @ahora DATETIME;
DECLARE @hoy DATETIME;
DECLARE @b DATETIME;
SET @ahora = GETDATE();
SET @hoy = DATEADD(dd, 0, DATEDIFF(dd, 0, @ahora));
SET @b = DATEADD(dd, 0, DATEDIFF(dd, 0, DATEADD(dd, 7, @ahora)));

IF DATEDIFF(dd, '19000101', @b) % 7 = 5 SET @b = DATEADD(dd, 2, @b);
IF DATEDIFF(dd, '19000101', @b) % 7 = 6 SET @b = DATEADD(dd, 1, @b);
IF (SELECT COUNT(*) FROM dbo.DiaFestivo WHERE fecha = CONVERT(DATE, @b)) > 0 SET @b = DATEADD(dd, 1, @b);
IF DATEDIFF(dd, '19000101', @b) % 7 = 5 SET @b = DATEADD(dd, 2, @b);
IF DATEDIFF(dd, '19000101', @b) % 7 = 6 SET @b = DATEADD(dd, 1, @b);
IF (SELECT COUNT(*) FROM dbo.DiaFestivo WHERE fecha = CONVERT(DATE, @b)) > 0 SET @b = DATEADD(dd, 1, @b);

/* CIT-000021  Roberto Jiménez con la Dra. Gabriela Gómez, día @b 10:00, pagada (validaciones de agendar).
   CIT-000022  Ana Vázquez con la Dra. Gabriela Gómez HOY a las 08:00, pagada: se genera la receta.
   CIT-000023  Carlos Herrera con la Dra. Gabriela Gómez AYER a las 09:00, pagada: pasa a "No acudio".
   CIT-000024  María Ruiz con el Dr. Ricardo Vargas, día @b 15:00, sin pagar: se paga (8 horas).
   CIT-000025  Fernanda Castillo con la Dra. Isabel Martínez, día @b 09:00, sin pagar desde hace 9 horas:
               se cancela por falta de pago.
   CIT-000026  Emilio Juárez con la Dra. Isabel Martínez, día @b 10:00, pagada: se cancela con 100%. */
INSERT INTO dbo.Cita (folio_cita, id_paciente, cedula_profesional, fecha_solicitud, fecha_hora_inicio, estatus) VALUES
    (N'CIT-000021', 1, N'31398696', DATEADD(hh, -3, @ahora), DATEADD(hh, 10, @b), N'Pagada pendiente por atender'),
    (N'CIT-000022', 4, N'31398696', DATEADD(dd, -3, @hoy), DATEADD(hh, 8, @hoy), N'Pagada pendiente por atender'),
    (N'CIT-000023', 5, N'31398696', DATEADD(dd, -4, @hoy), DATEADD(hh, 9, DATEADD(dd, -1, @hoy)), N'Pagada pendiente por atender'),
    (N'CIT-000024', 2, N'43834753', DATEADD(hh, -1, @ahora), DATEADD(hh, 15, @b), N'Agendada pendiente de pago'),
    (N'CIT-000025', 6, N'91599070', DATEADD(hh, -9, @ahora), DATEADD(hh, 9, @b), N'Agendada pendiente de pago'),
    (N'CIT-000026', 7, N'91599070', DATEADD(dd, -1, @ahora), DATEADD(hh, 10, @b), N'Pagada pendiente por atender');

INSERT INTO dbo.PagoCita (folio_cita, metodo_pago, estatus_pago, referencia_pago, fecha_pago, fecha_confirmacion) VALUES
    (N'CIT-000021', N'Tarjeta', N'Pagado', N'REF000021', DATEADD(hh, -2, @ahora), DATEADD(hh, -2, @ahora)),
    (N'CIT-000022', N'Efectivo', N'Pagado', N'REF000022', DATEADD(hh, 12, DATEADD(dd, -3, @hoy)), DATEADD(hh, 12, DATEADD(dd, -3, @hoy))),
    (N'CIT-000023', N'Transferencia', N'Pagado', N'REF000023', DATEADD(hh, 12, DATEADD(dd, -4, @hoy)), DATEADD(hh, 12, DATEADD(dd, -4, @hoy))),
    (N'CIT-000026', N'Tarjeta', N'Pagado', N'REF000026', DATEADD(hh, -23, @ahora), DATEADD(hh, -23, @ahora));

-- Bitácoras: el último movimiento de cada cita (las citas 21 a 26, cada movimiento)
INSERT INTO dbo.BitacoraEstatusCita (folio_cita, fecha_movimiento, estatus_cita, fecha_cita, id_especialidad, costo, politica_cancela, monto_devuelto) VALUES
    (N'CIT-000001', N'2026-09-01T10:00:00', N'Atendida', N'2026-09-01T09:00:00', 1, 950.00, NULL, NULL),
    (N'CIT-000002', N'2026-09-02T17:00:00', N'Atendida', N'2026-09-02T16:00:00', 2, 750.00, NULL, NULL),
    (N'CIT-000003', N'2026-09-03T12:00:00', N'Atendida', N'2026-09-03T11:00:00', 3, 800.00, NULL, NULL),
    (N'CIT-000004', N'2026-09-04T16:00:00', N'Atendida', N'2026-09-04T15:00:00', 4, 450.00, NULL, NULL),
    (N'CIT-000005', N'2026-09-07T11:00:00', N'Atendida', N'2026-09-07T10:00:00', 5, 900.00, NULL, NULL),
    (N'CIT-000006', N'2026-09-08T18:00:00', N'Atendida', N'2026-09-08T17:00:00', 6, 600.00, NULL, NULL),
    (N'CIT-000007', N'2026-09-09T10:00:00', N'Atendida', N'2026-09-09T09:00:00', 7, 700.00, NULL, NULL),
    (N'CIT-000008', N'2026-09-10T17:00:00', N'Atendida', N'2026-09-10T16:00:00', 8, 1200.00, NULL, NULL),
    (N'CIT-000009', N'2026-09-11T12:00:00', N'Atendida', N'2026-09-11T11:00:00', 9, 850.00, NULL, NULL),
    (N'CIT-000010', N'2026-09-14T16:00:00', N'Atendida', N'2026-09-14T15:00:00', 10, 650.00, NULL, NULL),
    (N'CIT-000011', N'2026-09-19T15:00:00', N'Cancelada paciente', N'2026-09-22T10:00:00', 1, 950.00, N'100%', 0.00),
    (N'CIT-000012', N'2026-09-22T04:00:00', N'Cancelada paciente', N'2026-09-23T16:00:00', 2, 750.00, N'50%', 0.00),
    (N'CIT-000013', N'2026-09-24T07:00:00', N'Cancelada paciente', N'2026-09-24T11:00:00', 3, 800.00, N'0%', 0.00),
    (N'CIT-000014', N'2026-09-23T10:00:00', N'Cancelada paciente', N'2026-09-25T16:00:00', 4, 450.00, N'100%', 0.00),
    (N'CIT-000015', N'2026-09-26T03:00:00', N'Cancelada doctor', N'2026-09-28T10:00:00', 5, 900.00, N'100%', 0.00),
    (N'CIT-000016', N'2026-09-28T14:00:00', N'Cancelada doctor', N'2026-09-29T16:00:00', 6, 600.00, N'100%', 0.00),
    (N'CIT-000017', N'2026-09-29T01:00:00', N'Cancelada doctor', N'2026-09-30T11:00:00', 7, 700.00, N'100%', 0.00),
    (N'CIT-000018', N'2026-09-26T18:00:00', N'Cancelada falta de pago', N'2026-10-01T16:00:00', 8, 1200.00, N'0%', 0.00),
    (N'CIT-000019', N'2026-09-27T18:00:00', N'Cancelada falta de pago', N'2026-10-02T10:00:00', 9, 850.00, N'0%', 0.00),
    (N'CIT-000020', N'2026-09-30T18:00:00', N'Cancelada falta de pago', N'2026-10-05T16:00:00', 10, 650.00, N'0%', 0.00),
    (N'CIT-000021', DATEADD(hh, -3, @ahora), N'Agendada pendiente de pago', DATEADD(hh, 10, @b), 1, 950.00, NULL, NULL),
    (N'CIT-000021', DATEADD(hh, -2, @ahora), N'Pagada pendiente por atender', DATEADD(hh, 10, @b), 1, 950.00, NULL, NULL),
    (N'CIT-000022', DATEADD(dd, -3, @hoy), N'Agendada pendiente de pago', DATEADD(hh, 8, @hoy), 1, 950.00, NULL, NULL),
    (N'CIT-000022', DATEADD(hh, 12, DATEADD(dd, -3, @hoy)), N'Pagada pendiente por atender', DATEADD(hh, 8, @hoy), 1, 950.00, NULL, NULL),
    (N'CIT-000023', DATEADD(dd, -4, @hoy), N'Agendada pendiente de pago', DATEADD(hh, 9, DATEADD(dd, -1, @hoy)), 1, 950.00, NULL, NULL),
    (N'CIT-000023', DATEADD(hh, 12, DATEADD(dd, -4, @hoy)), N'Pagada pendiente por atender', DATEADD(hh, 9, DATEADD(dd, -1, @hoy)), 1, 950.00, NULL, NULL),
    (N'CIT-000024', DATEADD(hh, -1, @ahora), N'Agendada pendiente de pago', DATEADD(hh, 15, @b), 2, 750.00, NULL, NULL),
    (N'CIT-000025', DATEADD(hh, -9, @ahora), N'Agendada pendiente de pago', DATEADD(hh, 9, @b), 3, 800.00, NULL, NULL),
    (N'CIT-000026', DATEADD(dd, -1, @ahora), N'Agendada pendiente de pago', DATEADD(hh, 10, @b), 3, 800.00, NULL, NULL),
    (N'CIT-000026', DATEADD(hh, -23, @ahora), N'Pagada pendiente por atender', DATEADD(hh, 10, @b), 3, 800.00, NULL, NULL);

INSERT INTO dbo.BitacoraHistorialCita (id_usuario, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta, cedula_profesional, estatus_consulta, id_especialidad, id_consultorio) VALUES
    (22, N'CIT-000001', N'2026-09-01', 9, 1, N'REC-000001', N'31398696', N'Atendida', 1, 1),
    (23, N'CIT-000002', N'2026-09-02', 16, 2, N'REC-000002', N'43834753', N'Atendida', 2, 2),
    (24, N'CIT-000003', N'2026-09-03', 11, 3, N'REC-000003', N'91599070', N'Atendida', 3, 3),
    (25, N'CIT-000004', N'2026-09-04', 15, 4, N'REC-000004', N'97543298', N'Atendida', 4, 4),
    (26, N'CIT-000005', N'2026-09-07', 10, 5, N'REC-000005', N'83849588', N'Atendida', 5, 5),
    (27, N'CIT-000006', N'2026-09-08', 17, 6, N'REC-000006', N'82199986', N'Atendida', 6, 6),
    (28, N'CIT-000007', N'2026-09-09', 9, 7, N'REC-000007', N'33371047', N'Atendida', 7, 7),
    (29, N'CIT-000008', N'2026-09-10', 16, 8, N'REC-000008', N'61506878', N'Atendida', 8, 8),
    (30, N'CIT-000009', N'2026-09-11', 11, 9, N'REC-000009', N'54276696', N'Atendida', 9, 9),
    (31, N'CIT-000010', N'2026-09-14', 15, 10, N'REC-000010', N'93827464', N'Atendida', 10, 10);

-- Ventas (el comprador no tiene que ser paciente)
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (1, N'Público en general', N'2026-09-15T11:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (2, NULL, N'2026-09-17T12:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (3, N'Mariana Torres', N'2026-09-18T13:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (4, N'Luis Ángel Pérez', N'2026-09-21T14:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (5, N'Público en general', N'2026-09-22T15:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (6, N'Roberto Díaz', N'2026-09-23T16:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (7, NULL, N'2026-09-24T11:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (8, N'Andrea Castillo', N'2026-09-25T12:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (9, N'Público en general', N'2026-09-28T13:15:00', N'Pagada', 0);
INSERT INTO dbo.Venta (id_cajero, nombre_comprador, fecha_venta, estatus, total) VALUES (10, N'Carlos Méndez', N'2026-09-29T14:15:00', N'Pagada', 0);

-- DetalleMedicamento: un medicamento por venta
INSERT INTO dbo.DetalleMedicamento (id_venta, id_medicamento, cantidad, subtotal) VALUES
    (1, 5, 3, 450.00),
    (2, 6, 3, 285.00),
    (3, 9, 1, 210.00),
    (4, 7, 1, 70.00),
    (5, 10, 3, 330.00),
    (6, 8, 1, 180.00),
    (7, 2, 3, 180.00),
    (8, 6, 3, 285.00),
    (9, 1, 3, 135.00),
    (10, 9, 2, 420.00);

INSERT INTO dbo.DetalleServicio (id_venta, id_servicio, cantidad, subtotal) VALUES
    (1, 1, 1, 80.00),
    (2, 2, 1, 150.00),
    (3, 3, 1, 200.00),
    (5, 5, 1, 450.00),
    (6, 6, 1, 500.00),
    (7, 7, 1, 700.00),
    (8, 8, 1, 120.00),
    (9, 9, 1, 50.00),
    (10, 10, 1, 180.00),
    (4, 4, 1, 350.00);

-- El total de cada venta se calcula con la función fn_TotalVenta
UPDATE dbo.Venta SET total = dbo.fn_TotalVenta(id_venta);

COMMIT TRANSACTION;
SELECT 'Datos de prueba insertados.' AS Resultado;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    DECLARE @msg NVARCHAR(2048);
    SET @msg = ERROR_MESSAGE();
    RAISERROR(@msg, 16, 1);
END CATCH;
GO

-- Se vuelven a encender los triggers de la bitácora
ENABLE TRIGGER dbo.trg_Cita_Insert ON dbo.Cita;
ENABLE TRIGGER dbo.trg_Cita_Update ON dbo.Cita;
GO

/* ---------------- Conteo de registros por tabla ---------------- */
SELECT (SELECT COUNT(*) FROM dbo.Rol)                   AS Rol,
       (SELECT COUNT(*) FROM dbo.Usuario)               AS Usuario,
       (SELECT COUNT(*) FROM dbo.Especialidad)          AS Especialidad,
       (SELECT COUNT(*) FROM dbo.Consultorio)           AS Consultorio,
       (SELECT COUNT(*) FROM dbo.Paciente)              AS Paciente,
       (SELECT COUNT(*) FROM dbo.Doctor)                AS Doctor,
       (SELECT COUNT(*) FROM dbo.Recepcionista)         AS Recepcionista,
       (SELECT COUNT(*) FROM dbo.Cajero)                AS Cajero,
       (SELECT COUNT(*) FROM dbo.HistorialMedico)       AS HistorialMedico,
       (SELECT COUNT(*) FROM dbo.DiaFestivo)            AS DiaFestivo,
       (SELECT COUNT(*) FROM dbo.Cita)                  AS Cita,
       (SELECT COUNT(*) FROM dbo.CancelacionCita)       AS CancelacionCita,
       (SELECT COUNT(*) FROM dbo.PagoCita)              AS PagoCita,
       (SELECT COUNT(*) FROM dbo.Receta)                AS Receta,
       (SELECT COUNT(*) FROM dbo.DetalleReceta)         AS DetalleReceta,
       (SELECT COUNT(*) FROM dbo.Medicamento)           AS Medicamento,
       (SELECT COUNT(*) FROM dbo.Servicio)              AS Servicio,
       (SELECT COUNT(*) FROM dbo.Venta)                 AS Venta,
       (SELECT COUNT(*) FROM dbo.DetalleMedicamento)    AS DetalleMedicamento,
       (SELECT COUNT(*) FROM dbo.DetalleServicio)       AS DetalleServicio,
       (SELECT COUNT(*) FROM dbo.BitacoraEstatusCita)   AS BitacoraEstatusCita,
       (SELECT COUNT(*) FROM dbo.BitacoraHistorialCita) AS BitacoraHistorialCita;
GO
