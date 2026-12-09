/* =====================================================================
   Sistema Gestor de Citas, Farmacia y Servicios Hospitalarios
   HospitalDB_completo.sql: crea TODA la base en un solo archivo
   1. Tablas  2. Bitácoras  3. Funciones (4)  4. Vistas (6)
   5. Procedimientos almacenados (4)  6. Triggers (3)
   Los datos de prueba (inserts) están en Datos.sql.
   Uso en SSMS:
   1. Ejecutar este archivo completo (F5).
   2. Ejecutar Datos.sql (los inserts de prueba).
   3. Generar Respaldo.bak (ver LEEME).
   ===================================================================== */

/* #####################################################################
   1. TABLAS
   ##################################################################### */
CREATE DATABASE HospitalDB;
GO
USE HospitalDB;
GO

CREATE TABLE dbo.Rol (
    id_rol      INT IDENTITY(1,1) NOT NULL,
    nombre      VARCHAR(30)       NOT NULL,
    CONSTRAINT PK_Rol PRIMARY KEY (id_rol),
    CONSTRAINT UQ_Rol_nombre UNIQUE (nombre)
);

CREATE TABLE dbo.Usuario (
    id_usuario        INT IDENTITY(1,1) NOT NULL,
    nombre            VARCHAR(100) NOT NULL,
    apellido_paterno  VARCHAR(60)  NOT NULL,
    apellido_materno  VARCHAR(60)  NULL,
    curp              VARCHAR(18)  NOT NULL,
    sexo              VARCHAR(20)  NULL,
    fecha_nacimiento  DATE         NOT NULL,
    direccion         VARCHAR(200) NULL,
    correo            VARCHAR(150) NOT NULL,
    telefono          VARCHAR(20)  NULL,
    nombre_usuario    VARCHAR(50)  NOT NULL,
    contrasena_hash   VARCHAR(255) NOT NULL,
    id_rol            INT          NOT NULL,
    activo            BIT          NOT NULL CONSTRAINT DF_Usuario_activo DEFAULT (1),
    fecha_registro    DATETIME     NOT NULL CONSTRAINT DF_Usuario_fecha_registro DEFAULT (GETDATE()),
    CONSTRAINT PK_Usuario PRIMARY KEY (id_usuario),
    CONSTRAINT UQ_Usuario_curp UNIQUE (curp),
    CONSTRAINT UQ_Usuario_correo UNIQUE (correo),
    CONSTRAINT UQ_Usuario_nombre_usuario UNIQUE (nombre_usuario),
    CONSTRAINT FK_Usuario_Rol FOREIGN KEY (id_rol) REFERENCES dbo.Rol (id_rol),
    CONSTRAINT CK_Usuario_sexo CHECK (sexo IN ('Femenino', 'Masculino', 'Otro')),
    CONSTRAINT CK_Usuario_curp CHECK (curp LIKE '__________________')
);

CREATE TABLE dbo.Especialidad (
    id_especialidad  INT IDENTITY(1,1) NOT NULL,
    nombre           VARCHAR(80)   NOT NULL,
    descripcion      VARCHAR(250)  NULL,
    costo_consulta   MONEY         NOT NULL,
    activa           BIT           NOT NULL CONSTRAINT DF_Especialidad_activa DEFAULT (1),
    CONSTRAINT PK_Especialidad PRIMARY KEY (id_especialidad),
    CONSTRAINT UQ_Especialidad_nombre UNIQUE (nombre),
    CONSTRAINT CK_Especialidad_costo CHECK (costo_consulta > 0)
);

CREATE TABLE dbo.Consultorio (
    id_consultorio  INT IDENTITY(1,1) NOT NULL,
    numero          VARCHAR(15)  NOT NULL,
    ubicacion       VARCHAR(100) NULL,
    activo          BIT          NOT NULL CONSTRAINT DF_Consultorio_activo DEFAULT (1),
    CONSTRAINT PK_Consultorio PRIMARY KEY (id_consultorio),
    CONSTRAINT UQ_Consultorio_numero UNIQUE (numero)
);

CREATE TABLE dbo.Paciente (
    id_paciente  INT IDENTITY(1,1) NOT NULL,
    id_usuario   INT NOT NULL,
    CONSTRAINT PK_Paciente PRIMARY KEY (id_paciente),
    CONSTRAINT UQ_Paciente_usuario UNIQUE (id_usuario),
    CONSTRAINT FK_Paciente_Usuario FOREIGN KEY (id_usuario) REFERENCES dbo.Usuario (id_usuario)
);

CREATE TABLE dbo.Doctor (
    cedula_profesional   VARCHAR(30) NOT NULL,
    id_usuario           INT         NOT NULL,
    id_especialidad      INT         NOT NULL,
    id_consultorio       INT         NOT NULL,
    hora_inicio_jornada  INT         NOT NULL,
    hora_fin_jornada     INT         NOT NULL,
    CONSTRAINT PK_Doctor PRIMARY KEY (cedula_profesional),
    CONSTRAINT UQ_Doctor_usuario UNIQUE (id_usuario),
    CONSTRAINT FK_Doctor_Usuario FOREIGN KEY (id_usuario) REFERENCES dbo.Usuario (id_usuario),
    CONSTRAINT FK_Doctor_Especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.Especialidad (id_especialidad),
    CONSTRAINT FK_Doctor_Consultorio FOREIGN KEY (id_consultorio) REFERENCES dbo.Consultorio (id_consultorio),
    CONSTRAINT CK_Doctor_jornada CHECK (hora_inicio_jornada BETWEEN 0 AND 23
                                        AND hora_fin_jornada BETWEEN 1 AND 24
                                        AND hora_fin_jornada > hora_inicio_jornada)
);

CREATE TABLE dbo.Recepcionista (
    id_recepcionista  INT IDENTITY(1,1) NOT NULL,
    id_usuario        INT NOT NULL,
    CONSTRAINT PK_Recepcionista PRIMARY KEY (id_recepcionista),
    CONSTRAINT UQ_Recepcionista_usuario UNIQUE (id_usuario),
    CONSTRAINT FK_Recepcionista_Usuario FOREIGN KEY (id_usuario) REFERENCES dbo.Usuario (id_usuario)
);

CREATE TABLE dbo.Cajero (
    id_cajero   INT IDENTITY(1,1) NOT NULL,
    id_usuario  INT NOT NULL,
    CONSTRAINT PK_Cajero PRIMARY KEY (id_cajero),
    CONSTRAINT UQ_Cajero_usuario UNIQUE (id_usuario),
    CONSTRAINT FK_Cajero_Usuario FOREIGN KEY (id_usuario) REFERENCES dbo.Usuario (id_usuario)
);

CREATE TABLE dbo.HistorialMedico (
    id_historial_medico    INT IDENTITY(1,1) NOT NULL,
    id_paciente            INT           NOT NULL,
    tipo_sangre            VARCHAR(3)    NULL,
    alergias               VARCHAR(500)  NULL,
    padecimientos_previos  VARCHAR(1000) NULL,
    peso                   MONEY         NULL,   -- kg double
    estatura               MONEY         NULL,   -- m
    CONSTRAINT PK_HistorialMedico PRIMARY KEY (id_historial_medico),
    CONSTRAINT UQ_HistorialMedico_paciente UNIQUE (id_paciente),
    CONSTRAINT FK_HistorialMedico_Paciente FOREIGN KEY (id_paciente) REFERENCES dbo.Paciente (id_paciente),
    CONSTRAINT CK_HistorialMedico_sangre CHECK (tipo_sangre IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT CK_HistorialMedico_peso CHECK (peso > 0),
    CONSTRAINT CK_HistorialMedico_estatura CHECK (estatura > 0)
);

-- Dias festivos
CREATE TABLE dbo.DiaFestivo (
    fecha        DATE         NOT NULL,
    descripcion  VARCHAR(100) NOT NULL,
    CONSTRAINT PK_DiaFestivo PRIMARY KEY (fecha)
);

CREATE TABLE dbo.Cita (
    folio_cita          VARCHAR(30) NOT NULL,
    id_paciente         INT         NOT NULL,
    cedula_profesional  VARCHAR(30) NOT NULL,
    fecha_solicitud     DATETIME    NOT NULL CONSTRAINT DF_Cita_fecha_solicitud DEFAULT (GETDATE()),
    fecha_hora_inicio   DATETIME    NOT NULL,
    estatus             VARCHAR(35) NOT NULL CONSTRAINT DF_Cita_estatus DEFAULT ('Agendada pendiente de pago'),
    CONSTRAINT PK_Cita PRIMARY KEY (folio_cita),
    CONSTRAINT UQ_Cita_folio_paciente UNIQUE (folio_cita, id_paciente),   -- para la FK compuesta de DetalleReceta
    CONSTRAINT FK_Cita_Paciente FOREIGN KEY (id_paciente) REFERENCES dbo.Paciente (id_paciente),
    CONSTRAINT FK_Cita_Doctor FOREIGN KEY (cedula_profesional) REFERENCES dbo.Doctor (cedula_profesional),
    CONSTRAINT CK_Cita_estatus CHECK (estatus IN ('Agendada pendiente de pago', 'Pagada pendiente por atender',
                                                  'Cancelada falta de pago', 'Cancelada paciente', 'Cancelada doctor',
                                                  'Atendida', 'No acudio')),
    CONSTRAINT CK_Cita_en_punto CHECK (DATEPART(mi, fecha_hora_inicio) = 0 AND DATEPART(ss, fecha_hora_inicio) = 0)
);

CREATE TABLE dbo.CancelacionCita (
    id_cancelacion     INT IDENTITY(1,1) NOT NULL,
    folio_cita         VARCHAR(30)   NOT NULL,
    tipo_cancelacion   VARCHAR(30)   NOT NULL,
    aplica_politica    BIT           NOT NULL,
    motivo             VARCHAR(250)  NULL,
    fecha_cancelacion  DATETIME      NOT NULL CONSTRAINT DF_Cancelacion_fecha DEFAULT (GETDATE()),
    monto_devuelto     MONEY         NOT NULL CONSTRAINT DF_Cancelacion_monto DEFAULT (0),
    CONSTRAINT PK_CancelacionCita PRIMARY KEY (id_cancelacion),
    CONSTRAINT UQ_CancelacionCita_folio UNIQUE (folio_cita),
    CONSTRAINT FK_CancelacionCita_Cita FOREIGN KEY (folio_cita) REFERENCES dbo.Cita (folio_cita),
    CONSTRAINT CK_CancelacionCita_tipo CHECK (tipo_cancelacion IN ('Paciente', 'Doctor', 'Falta de pago')),
    CONSTRAINT CK_CancelacionCita_monto CHECK (monto_devuelto >= 0)
);


CREATE TABLE dbo.PagoCita (
    id_pago_cita        INT IDENTITY(1,1) NOT NULL,
    folio_cita          VARCHAR(30)  NOT NULL,
    metodo_pago         VARCHAR(30)  NOT NULL,
    estatus_pago        VARCHAR(20)  NOT NULL,
    referencia_pago     VARCHAR(100) NULL,
    fecha_pago          DATETIME     NULL,
    fecha_confirmacion  DATETIME     NULL,
    CONSTRAINT PK_PagoCita PRIMARY KEY (id_pago_cita),
    CONSTRAINT UQ_PagoCita_folio UNIQUE (folio_cita),
    CONSTRAINT FK_PagoCita_Cita FOREIGN KEY (folio_cita) REFERENCES dbo.Cita (folio_cita),
    CONSTRAINT CK_PagoCita_metodo CHECK (metodo_pago IN ('Tarjeta', 'Efectivo', 'Transferencia')),
    CONSTRAINT CK_PagoCita_estatus CHECK (estatus_pago IN ('Pendiente', 'Pagado', 'Reembolsado'))
);

CREATE TABLE dbo.Receta (
    folio_receta   VARCHAR(30)   NOT NULL,
    folio_cita     VARCHAR(30)   NOT NULL,
    fecha_emision  DATETIME      NOT NULL CONSTRAINT DF_Receta_fecha DEFAULT (GETDATE()),
    diagnostico    VARCHAR(1000) NOT NULL,
    observaciones  VARCHAR(1000) NOT NULL,
    CONSTRAINT PK_Receta PRIMARY KEY (folio_receta),
    CONSTRAINT UQ_Receta_folio_cita UNIQUE (folio_cita),       
    CONSTRAINT FK_Receta_Cita FOREIGN KEY (folio_cita) REFERENCES dbo.Cita (folio_cita)
);

-- Llave primaria compuesta: folio_cita + id_paciente + nombre_medicamento
CREATE TABLE dbo.DetalleReceta (
    folio_cita          VARCHAR(30)  NOT NULL,
    id_paciente         INT          NOT NULL,
    nombre_medicamento  VARCHAR(120) NOT NULL,
    dosis               VARCHAR(100) NOT NULL,
    frecuencia          VARCHAR(100) NOT NULL,
    duracion            VARCHAR(100) NULL,
    indicaciones        VARCHAR(500) NULL,
    CONSTRAINT PK_DetalleReceta PRIMARY KEY (folio_cita, id_paciente, nombre_medicamento),
    CONSTRAINT FK_DetalleReceta_Receta FOREIGN KEY (folio_cita) REFERENCES dbo.Receta (folio_cita),
    CONSTRAINT FK_DetalleReceta_Cita FOREIGN KEY (folio_cita, id_paciente) REFERENCES dbo.Cita (folio_cita, id_paciente)
);

CREATE TABLE dbo.Medicamento (
    id_medicamento  INT IDENTITY(1,1) NOT NULL,
    nombre          VARCHAR(120)  NOT NULL,
    descripcion     VARCHAR(500)  NULL,
    precio          MONEY         NOT NULL,
    existencias     INT           NOT NULL,
    activo          BIT           NOT NULL CONSTRAINT DF_Medicamento_activo DEFAULT (1),
    CONSTRAINT PK_Medicamento PRIMARY KEY (id_medicamento),
    CONSTRAINT UQ_Medicamento_nombre UNIQUE (nombre),
    CONSTRAINT CK_Medicamento_precio CHECK (precio >= 0),
    CONSTRAINT CK_Medicamento_existencias CHECK (existencias >= 0)
);

CREATE TABLE dbo.Servicio (
    id_servicio  INT IDENTITY(1,1) NOT NULL,
    nombre       VARCHAR(100)  NOT NULL,
    descripcion  VARCHAR(500)  NULL,
    precio       MONEY         NOT NULL,
    activo       BIT           NOT NULL CONSTRAINT DF_Servicio_activo DEFAULT (1),
    CONSTRAINT PK_Servicio PRIMARY KEY (id_servicio),
    CONSTRAINT UQ_Servicio_nombre UNIQUE (nombre),
    CONSTRAINT CK_Servicio_precio CHECK (precio >= 0)
);

CREATE TABLE dbo.Venta (
    id_venta          INT IDENTITY(1,1) NOT NULL,
    id_cajero         INT           NOT NULL,
    nombre_comprador  VARCHAR(150)  NULL,     -- el comprador no tiene que ser paciente
    fecha_venta       DATETIME      NOT NULL CONSTRAINT DF_Venta_fecha DEFAULT (GETDATE()),
    estatus           VARCHAR(20)   NOT NULL CONSTRAINT DF_Venta_estatus DEFAULT ('Abierta'),
    total             MONEY         NOT NULL CONSTRAINT DF_Venta_total DEFAULT (0),
    CONSTRAINT PK_Venta PRIMARY KEY (id_venta),
    CONSTRAINT FK_Venta_Cajero FOREIGN KEY (id_cajero) REFERENCES dbo.Cajero (id_cajero),
    CONSTRAINT CK_Venta_estatus CHECK (estatus IN ('Abierta', 'Pagada', 'Cancelada')),
    CONSTRAINT CK_Venta_total CHECK (total >= 0)
);

CREATE TABLE dbo.DetalleMedicamento (
    id_det_med      INT IDENTITY(1,1) NOT NULL,
    id_venta        INT           NOT NULL,
    id_medicamento  INT           NOT NULL,
    cantidad        INT           NOT NULL,
    subtotal        MONEY         NOT NULL,
    CONSTRAINT PK_DetalleMedicamento PRIMARY KEY (id_det_med),
    CONSTRAINT FK_DetalleMedicamento_Venta FOREIGN KEY (id_venta) REFERENCES dbo.Venta (id_venta),
    CONSTRAINT FK_DetalleMedicamento_Medicamento FOREIGN KEY (id_medicamento) REFERENCES dbo.Medicamento (id_medicamento),
    CONSTRAINT CK_DetalleMedicamento_cantidad CHECK (cantidad > 0),
    CONSTRAINT CK_DetalleMedicamento_subtotal CHECK (subtotal >= 0)
);

CREATE TABLE dbo.DetalleServicio (
    id_det_ser   INT IDENTITY(1,1) NOT NULL,
    id_venta     INT           NOT NULL,
    id_servicio  INT           NOT NULL,
    cantidad     INT           NOT NULL,
    subtotal     MONEY         NOT NULL,
    CONSTRAINT PK_DetalleServicio PRIMARY KEY (id_det_ser),
    CONSTRAINT FK_DetalleServicio_Venta FOREIGN KEY (id_venta) REFERENCES dbo.Venta (id_venta),
    CONSTRAINT FK_DetalleServicio_Servicio FOREIGN KEY (id_servicio) REFERENCES dbo.Servicio (id_servicio),
    CONSTRAINT CK_DetalleServicio_cantidad CHECK (cantidad > 0),
    CONSTRAINT CK_DetalleServicio_subtotal CHECK (subtotal >= 0)
);
GO
GO

/* #####################################################################
   2. BITÁCORAS
   ##################################################################### */
CREATE TABLE dbo.BitacoraEstatusCita (
    id_bitacora       INT IDENTITY(1,1) NOT NULL,
    folio_cita        VARCHAR(30)   NOT NULL,
    fecha_movimiento  DATETIME      NOT NULL CONSTRAINT DF_BitEstatus_fecha DEFAULT (GETDATE()),
    estatus_cita      VARCHAR(35)   NOT NULL,
    fecha_cita        DATETIME      NOT NULL,
    id_especialidad   INT           NOT NULL,
    costo             MONEY         NOT NULL,
    politica_cancela  VARCHAR(30)   NULL,
    monto_devuelto    MONEY         NULL,
    CONSTRAINT PK_BitacoraEstatusCita PRIMARY KEY (id_bitacora),
    CONSTRAINT FK_BitEstatus_Cita FOREIGN KEY (folio_cita) REFERENCES dbo.Cita (folio_cita),
    CONSTRAINT FK_BitEstatus_Especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.Especialidad (id_especialidad)
);

CREATE TABLE dbo.BitacoraHistorialCita (
    id_historial        INT IDENTITY(1,1) NOT NULL,
    id_usuario          INT          NULL,     -- NULL cuando el movimiento lo hace el sistema
    folio_cita          VARCHAR(30)  NOT NULL,
    fecha_cita          DATE         NOT NULL,
    hora_cita           INT          NOT NULL, 
    id_paciente         INT          NOT NULL,
    folio_receta        VARCHAR(30)  NULL,     -- NULL si el paciente no acudio
    cedula_profesional  VARCHAR(30)  NOT NULL,
    estatus_consulta    VARCHAR(20)  NOT NULL,
    id_especialidad     INT          NOT NULL,
    id_consultorio      INT          NOT NULL,
    CONSTRAINT PK_BitacoraHistorialCita PRIMARY KEY (id_historial),
    CONSTRAINT FK_BitHist_Usuario FOREIGN KEY (id_usuario) REFERENCES dbo.Usuario (id_usuario),
    CONSTRAINT FK_BitHist_Cita FOREIGN KEY (folio_cita) REFERENCES dbo.Cita (folio_cita),
    CONSTRAINT FK_BitHist_Paciente FOREIGN KEY (id_paciente) REFERENCES dbo.Paciente (id_paciente),
    CONSTRAINT FK_BitHist_Receta FOREIGN KEY (folio_receta) REFERENCES dbo.Receta (folio_receta),
    CONSTRAINT FK_BitHist_Doctor FOREIGN KEY (cedula_profesional) REFERENCES dbo.Doctor (cedula_profesional),
    CONSTRAINT FK_BitHist_Especialidad FOREIGN KEY (id_especialidad) REFERENCES dbo.Especialidad (id_especialidad),
    CONSTRAINT FK_BitHist_Consultorio FOREIGN KEY (id_consultorio) REFERENCES dbo.Consultorio (id_consultorio),
    CONSTRAINT CK_BitHist_estatus CHECK (estatus_consulta IN ('Atendida', 'No acudio')),
    CONSTRAINT CK_BitHist_hora CHECK (hora_cita BETWEEN 0 AND 23)
);
GO

/* Permisos: las bitácoras solo permiten consulta e inserción.
   Se niega actualizar y borrar a todos los usuarios de la base (PUBLIC). */
DENY UPDATE, DELETE ON dbo.BitacoraEstatusCita TO PUBLIC;
DENY UPDATE, DELETE ON dbo.BitacoraHistorialCita TO PUBLIC;
GO

/* VISTA vw_BitacoraCitasPaciente: historial de las citas de cada paciente a
   partir de la bitácora de estatus (cada renglón es un movimiento: agendada,
   pagada, atendida, cancelada...), con el diagnóstico si la cita tiene receta.
   La consulta la aplicación (pasando el id_paciente o el nombre) para
   mostrársela al médico. */
CREATE VIEW dbo.vw_BitacoraCitasPaciente
AS
SELECT  b.id_bitacora,
        b.fecha_movimiento,
        b.folio_cita,
        b.fecha_cita,
        b.estatus_cita,
        c.id_paciente,
        RTRIM(up.nombre + ' ' + up.apellido_paterno + ' ' + ISNULL(up.apellido_materno, '')) AS nombre_paciente,
        c.cedula_profesional,
        RTRIM(ud.nombre + ' ' + ud.apellido_paterno + ' ' + ISNULL(ud.apellido_materno, '')) AS nombre_doctor,
        e.nombre                                                                               AS especialidad,
        b.costo,
        b.politica_cancela,
        b.monto_devuelto,
        r.diagnostico
FROM dbo.BitacoraEstatusCita b
INNER JOIN dbo.Cita c          ON c.folio_cita = b.folio_cita
INNER JOIN dbo.Paciente p      ON p.id_paciente = c.id_paciente
INNER JOIN dbo.Usuario up      ON up.id_usuario = p.id_usuario
INNER JOIN dbo.Doctor d        ON d.cedula_profesional = c.cedula_profesional
INNER JOIN dbo.Usuario ud      ON ud.id_usuario = d.id_usuario
INNER JOIN dbo.Especialidad e  ON e.id_especialidad = b.id_especialidad
LEFT JOIN dbo.Receta r         ON r.folio_cita = b.folio_cita;
GO

/* Consultas de ejemplo:
SELECT * FROM dbo.BitacoraEstatusCita ORDER BY id_bitacora DESC;
SELECT * FROM dbo.BitacoraHistorialCita ORDER BY id_historial DESC;
SELECT * FROM dbo.vw_BitacoraCitasPaciente WHERE id_paciente = 1;
*/
GO

/* #####################################################################
   3. FUNCIONES
   ##################################################################### */
/* fn_CalcularEdad
   Años cumplidos a la fecha de hoy. DATEDIFF(yy) cuenta cambios de año */
CREATE FUNCTION dbo.fn_CalcularEdad (@id_paciente INT)
RETURNS INT
AS
BEGIN
    DECLARE @nacimiento DATE
    DECLARE @hoy DATE
    DECLARE @edad INT

    SELECT @nacimiento = u.fecha_nacimiento
    FROM Paciente AS p
    JOIN Usuario AS u ON u.id_usuario = p.id_usuario
    WHERE p.id_paciente = @id_paciente

    IF @nacimiento IS NULL RETURN NULL          -- si el paciente no existe

    SET @hoy = CONVERT(DATE, GETDATE())
    SET @edad = DATEDIFF(yy, @nacimiento, @hoy)
    IF DATEADD(yy, @edad, @nacimiento) > @hoy   -- todavia no cumple anos este año
        SET @edad = @edad - 1
    RETURN @edad
END;
GO

/* fn_DoctorDisponible
   Devuelve 1 si la cita de 1 hora que inicia en @inicio puede agendarse con
   el doctor: entre 48 h y 3 meses a partir de ahora, en punto, de lunes a
   viernes, fuera de di­as festivos, dentro de su jornada y sin otra cita. */
CREATE FUNCTION dbo.fn_DoctorDisponible (@cedula_profesional VARCHAR(30), @inicio DATETIME)
RETURNS VARCHAR(100)
AS
BEGIN
    DECLARE @ahora DATETIME
    DECLARE @hi INT
    DECLARE @hf INT
    DECLARE @festivo VARCHAR(100)
    SET @ahora = GETDATE()

    SELECT @hi = d.hora_inicio_jornada, @hf = d.hora_fin_jornada
    FROM Doctor AS d
    JOIN Usuario AS u ON u.id_usuario = d.id_usuario
    WHERE d.cedula_profesional = @cedula_profesional AND u.activo = 1

    IF @hi IS NULL
        RETURN 'El doctor no existe o esta inactivo'
    IF @inicio < DATEADD(hh, 48, @ahora)
        RETURN 'Debe agendarse con al menos 48 horas de anticipacion'
    IF @inicio > DATEADD(mm, 3, @ahora)
        RETURN 'No puede agendarse con mas de 3 meses de anticipacion'
    IF DATEPART(mi, @inicio) <> 0 OR DATEPART(ss, @inicio) <> 0
        RETURN 'Las citas inician en punto (por ejemplo 10:00)'
    IF DATEDIFF(dd, '19000101', @inicio) % 7 >= 5
        RETURN 'El doctor no atiende sabado ni domingo'

    SELECT @festivo = descripcion FROM DiaFestivo WHERE fecha = CONVERT(DATE, @inicio)
    IF @festivo IS NOT NULL
        RETURN 'Es dia festivo (' + @festivo + ')'

    IF DATEPART(hh, @inicio) < @hi OR DATEPART(hh, @inicio) > @hf - 1
        RETURN 'Fuera del horario del doctor ('
               + RIGHT('0' + CONVERT(VARCHAR(2), @hi), 2) + ':00 a '
               + RIGHT('0' + CONVERT(VARCHAR(2), @hf), 2) + ':00)'

    IF (SELECT COUNT(*) FROM Cita
        WHERE cedula_profesional = @cedula_profesional
          AND estatus NOT LIKE 'Cancelada%'
          AND fecha_hora_inicio < DATEADD(hh, 1, @inicio)
          AND DATEADD(hh, 1, fecha_hora_inicio) > @inicio) > 0
        RETURN 'El doctor ya tiene una cita a esa hora'

    RETURN 'Disponible'
END;
GO

 --fn_PorcentajeDevolucion
CREATE FUNCTION dbo.fn_PorcentajeDevolucion (@folio_cita VARCHAR(30), @quien_cancela VARCHAR(30))
RETURNS INT
AS
BEGIN
    DECLARE @inicio DATETIME
    DECLARE @minutos INT

    SELECT @inicio = fecha_hora_inicio FROM Cita WHERE folio_cita = @folio_cita
    IF @inicio IS NULL RETURN NULL               -- la cita no existe

    IF @quien_cancela = 'Doctor' RETURN 100
    IF @quien_cancela = 'Falta de pago' RETURN 0

    SET @minutos = DATEDIFF(mi, GETDATE(), @inicio)  -- tiempo que falta para la cita
    IF @minutos >= 48 * 60 RETURN 100
    IF @minutos >= 24 * 60 RETURN 50
    RETURN 0
END;
GO 

--fn_TotalVenta
CREATE FUNCTION dbo.fn_TotalVenta (@id_venta INT)
RETURNS MONEY
AS
BEGIN
    DECLARE @total MONEY
    SET @total = ISNULL((SELECT SUM(subtotal) FROM dbo.DetalleMedicamento WHERE id_venta = @id_venta), 0)
               + ISNULL((SELECT SUM(subtotal) FROM dbo.DetalleServicio   WHERE id_venta = @id_venta), 0)
    RETURN @total
END;
GO
GO

/* #####################################################################
   4. VISTAS
   ##################################################################### */
/*
   Los nombres se arman con + e ISNULL (el apellido materno puede ser NULL)
   y RTRIM quita el espacio final cuando no hay apellido materno.
 */

--VISTA 1 vw_ComprobanteCita: datos del comprobante que recibe el paciente 

CREATE VIEW dbo.vw_ComprobanteCita
AS
SELECT  c.folio_cita,
        c.id_paciente,
        RTRIM(up.nombre + ' ' + up.apellido_paterno + ' ' + ISNULL(up.apellido_materno, '')) AS nombre_paciente,
        CONVERT(DATE, c.fecha_hora_inicio)                                                     AS fecha,
        RIGHT('0' + CONVERT(VARCHAR(2), DATEPART(hh, c.fecha_hora_inicio)), 2) + ':00 - '
          + RIGHT('0' + CONVERT(VARCHAR(2), DATEPART(hh, DATEADD(hh, 1, c.fecha_hora_inicio))), 2) + ':00' AS horario,
        co.numero                                                                              AS consultorio,
        co.ubicacion,
        e.nombre                                                                               AS especialidad,
        RTRIM(ud.nombre + ' ' + ud.apellido_paterno + ' ' + ISNULL(ud.apellido_materno, '')) AS doctor,
        d.cedula_profesional,
        e.costo_consulta                                                                       AS costo,
        'LP-' + REPLACE(c.folio_cita, 'CIT-', '') + '-' + d.cedula_profesional                AS linea_pago,
        DATEADD(hh, 8, c.fecha_solicitud)                                                      AS fecha_limite_pago,
        c.estatus,
        'Tiene 8 horas a partir de la solicitud para pagar; si no, la cita se cancela.'         AS leyenda_pago,
        'Cancelacion: 48 h o mas antes, 100%; de 24 a 48 h, 50%; menos de 24 h, 0%.'           AS leyenda_cancelacion
FROM dbo.Cita c
INNER JOIN dbo.Paciente p      ON p.id_paciente = c.id_paciente
INNER JOIN dbo.Usuario up      ON up.id_usuario = p.id_usuario
INNER JOIN dbo.Doctor d        ON d.cedula_profesional = c.cedula_profesional
INNER JOIN dbo.Usuario ud      ON ud.id_usuario = d.id_usuario
INNER JOIN dbo.Especialidad e  ON e.id_especialidad = d.id_especialidad
INNER JOIN dbo.Consultorio co  ON co.id_consultorio = d.id_consultorio;
GO

/* VISTA 2 vw_RecetaMedica: encabezado de la receta armado con joins a partir del folio de la cita. 
  Los medicamentos estan en vw_RecetaMedicamentos */
CREATE VIEW dbo.vw_RecetaMedica
AS
SELECT  r.folio_receta,
        r.fecha_emision,
        RTRIM(ud.nombre + ' ' + ud.apellido_paterno + ' ' + ISNULL(ud.apellido_materno, '')) AS nombre_doctor,
        d.cedula_profesional,
        e.nombre                                                                               AS especialidad,
        RTRIM(up.nombre + ' ' + up.apellido_paterno + ' ' + ISNULL(up.apellido_materno, '')) AS nombre_paciente,
        dbo.fn_CalcularEdad(p.id_paciente)                                                    AS edad,
        r.diagnostico,
        r.observaciones,
        c.folio_cita
FROM dbo.Receta r
INNER JOIN dbo.Cita c          ON c.folio_cita = r.folio_cita
INNER JOIN dbo.Paciente p      ON p.id_paciente = c.id_paciente
INNER JOIN dbo.Usuario up      ON up.id_usuario = p.id_usuario
INNER JOIN dbo.Doctor d        ON d.cedula_profesional = c.cedula_profesional
INNER JOIN dbo.Usuario ud      ON ud.id_usuario = d.id_usuario
INNER JOIN dbo.Especialidad e  ON e.id_especialidad = d.id_especialidad;
GO

--VISTA 3 vw_RecetaMedicamentos: medicamentos de cada receta

CREATE VIEW dbo.vw_RecetaMedicamentos
AS
SELECT  r.folio_receta,
        r.folio_cita,
        dr.nombre_medicamento,
        dr.dosis,
        dr.frecuencia,
        dr.duracion,
        dr.indicaciones
FROM dbo.Receta r
INNER JOIN dbo.DetalleReceta dr ON dr.folio_cita = r.folio_cita;
GO

/* VISTA 4 vw_HistorialCitasPaciente: todas las citas de cada paciente con su
   estatus, para filtrar por fecha o estatus en la vista del paciente.
   El estatus del pago y el folio de la receta se obtienen con subconsultas
   (cada cita tiene maximo un pago y una receta). */
CREATE VIEW dbo.vw_HistorialCitasPaciente
AS
SELECT  c.id_paciente,
        RTRIM(up.nombre + ' ' + up.apellido_paterno + ' ' + ISNULL(up.apellido_materno, '')) AS nombre_paciente,
        c.folio_cita,
        c.fecha_hora_inicio,
        DATEADD(hh, 1, c.fecha_hora_inicio)                                                    AS fecha_hora_fin,
        e.nombre                                                                               AS especialidad,
        RTRIM(ud.nombre + ' ' + ud.apellido_paterno + ' ' + ISNULL(ud.apellido_materno, '')) AS doctor,
        co.numero                                                                              AS consultorio,
        e.costo_consulta                                                                       AS costo,
        c.estatus,
        (SELECT pg.estatus_pago FROM dbo.PagoCita pg WHERE pg.folio_cita = c.folio_cita)       AS estatus_pago,
        (SELECT r.folio_receta FROM dbo.Receta r WHERE r.folio_cita = c.folio_cita)            AS folio_receta
FROM dbo.Cita c
INNER JOIN dbo.Paciente p      ON p.id_paciente = c.id_paciente
INNER JOIN dbo.Usuario up      ON up.id_usuario = p.id_usuario
INNER JOIN dbo.Doctor d        ON d.cedula_profesional = c.cedula_profesional
INNER JOIN dbo.Usuario ud      ON ud.id_usuario = d.id_usuario
INNER JOIN dbo.Especialidad e  ON e.id_especialidad = d.id_especialidad
INNER JOIN dbo.Consultorio co  ON co.id_consultorio = d.id_consultorio;
GO

/* VISTA 5 vw_AgendaDoctor: citas que ocupan la agenda de cada doctor
   quitando las canceladas. */
CREATE VIEW dbo.vw_AgendaDoctor
AS
SELECT  d.cedula_profesional,
        RTRIM(ud.nombre + ' ' + ud.apellido_paterno + ' ' + ISNULL(ud.apellido_materno, '')) AS doctor,
        e.nombre                                                                               AS especialidad,
        co.numero                                                                              AS consultorio,
        d.hora_inicio_jornada,
        d.hora_fin_jornada,
        c.folio_cita,
        c.fecha_hora_inicio,
        DATEADD(hh, 1, c.fecha_hora_inicio)                                                    AS fecha_hora_fin,
        RTRIM(up.nombre + ' ' + up.apellido_paterno + ' ' + ISNULL(up.apellido_materno, '')) AS paciente,
        c.estatus
FROM dbo.Cita c
INNER JOIN dbo.Doctor d        ON d.cedula_profesional = c.cedula_profesional
INNER JOIN dbo.Usuario ud      ON ud.id_usuario = d.id_usuario
INNER JOIN dbo.Especialidad e  ON e.id_especialidad = d.id_especialidad
INNER JOIN dbo.Consultorio co  ON co.id_consultorio = d.id_consultorio
INNER JOIN dbo.Paciente p      ON p.id_paciente = c.id_paciente
INNER JOIN dbo.Usuario up      ON up.id_usuario = p.id_usuario
WHERE NOT (c.estatus LIKE 'Cancelada%');
GO
GO

/* #####################################################################
   5. PROCEDIMIENTOS ALMACENADOS
   ##################################################################### */
/*
   PROCEDIMIENTOS ALMACENADOS (4)
   1. sp_PagarCita               2. sp_ActualizarEstatusCitas
   3. sp_GenerarReceta           4. sp_AltaDoctor
   Las consultas (citas del médico, recetas del médico, historial y bitácora
   del paciente) se hacen con las vistas, el ticket con la función
   fn_TotalVenta y la baja de un doctor con el trigger trg_Doctor_Delete.
   Todos usan una transacción con TRY/CATCH: si una regla no
   se cumple se lanza THROW con su código (50030, 50040, ...), el CATCH deshace
   la transacción y vuelve a lanzar el error para que la aplicación lo muestre.
   Los cambios de estatus de la cita los registra en la bitácora el trigger
   trg_Cita_Update (sección 6).
*/

/* ---------------------------------------------------------------------
   1. sp_PagarCita  (Actualizar estatus: pendiente por pagar -> pendiente por atender)
   El paciente paga su cita dentro de las 8 horas siguientes a la solicitud.
   También la puede registrar la recepcionista o el administrador.
   --------------------------------------------------------------------- */
CREATE PROCEDURE dbo.sp_PagarCita
    @folio_cita   VARCHAR(30),  
    @metodo_pago  VARCHAR(30), 
    @id_usuario   INT          
AS
BEGIN
    -- Evita que SQL Server devuelva el mensaje con el número de filas afectadas en cada instrucción
    SET NOCOUNT ON;

    -- Declaración de variables locales para almacenar datos durante la ejecución
    DECLARE @ahora DATETIME = GETDATE();      
    DECLARE @rol VARCHAR(30);               
    DECLARE @id_paciente_usuario INT;        
    DECLARE @id_paciente INT;                
    DECLARE @estatus VARCHAR(35);             
    DECLARE @solicitud DATETIME;             
    DECLARE @referencia VARCHAR(100);          

    BEGIN TRY
        -- Inicio de la transacción explícita: garantiza que todas las operaciones se completen o ninguna
        BEGIN TRANSACTION;

        -- 1. CONSULTA DE PERMISOS Y ROL DEL USUARIO
        -- Obtiene el rol del usuario activo y, en caso de ser un paciente, recupera su id_paciente
        SELECT @rol = r.nombre,
               @id_paciente_usuario = (SELECT p.id_paciente FROM dbo.Paciente p WHERE p.id_usuario = u.id_usuario)
        FROM dbo.Usuario u
        INNER JOIN dbo.Rol r ON r.id_rol = u.id_rol
        WHERE u.id_usuario = @id_usuario AND u.activo = 1;

        -- 2. CONSULTA DEL ESTADO ACTUAL DE LA CITA
        SELECT @id_paciente = id_paciente, 
               @estatus = estatus, 
               @solicitud = fecha_solicitud
        FROM dbo.Cita 
        WHERE folio_cita = @folio_cita;

        -- 3. VALIDACIONES DE NEGOCIO (Si alguna falla, interrumpe con THROW)
        IF @estatus IS NULL
            THROW 50030, N'La cita no existe.', 1;

        -- Validar permisos de acceso:
        -- - Si es 'Paciente', debe ser el dueño exacto de la cita, O debe tener rol de 'Recepcionista' o 'Administrador'.
        IF @rol IS NULL OR (@rol = 'Paciente' AND ISNULL(@id_paciente_usuario, 0) <> @id_paciente)
           OR @rol NOT IN ('Paciente', 'Recepcionista', 'Administrador')
            THROW 50034, N'Solo el paciente de la cita, la recepcionista o el administrador pueden registrar el pago.', 1;

        -- Validar que el estatus permita realizar el pago
        IF @estatus <> 'Agendada pendiente de pago'
            THROW 50031, N'Solo se pagan citas con estatus «Agendada pendiente de pago».', 1;

        -- Validar la regla de vigencia: no deben haber transcurrido más de 8 horas desde la solicitud
        IF @ahora > DATEADD(hh, 8, @solicitud)
            THROW 50032, N'Venció el plazo de 8 horas para pagar; la cita se cancela por falta de pago.', 1;

        -- Validar que el método de pago sea uno de los permitidos
        IF ISNULL(@metodo_pago, '') NOT IN ('Tarjeta', 'Efectivo', 'Transferencia')
            THROW 50033, N'Método de pago no válido.', 1;

        -- 4. PROCESAMIENTO DEL PAGO Y ACTUALIZACIÓN
        -- Genera el formato "PAG-12345-20261208"
        SET @referencia = 'PAG-' + REPLACE(@folio_cita, 'CIT-', '') + '-' + CONVERT(VARCHAR(8), @ahora, 112);

        -- Inserta el registro en la tabla de pagos
        INSERT INTO dbo.PagoCita (folio_cita, metodo_pago, estatus_pago, referencia_pago, fecha_pago, fecha_confirmacion)
        VALUES (@folio_cita, @metodo_pago, 'Pagado', @referencia, @ahora, @ahora);

        -- Cambia el estatus de la cita para indicar que ya está pagada
        UPDATE dbo.Cita 
        SET estatus = 'Pagada pendiente por atender' 
        WHERE folio_cita = @folio_cita;

        -- Confirma de manera definitiva los cambios en la base de datos
        COMMIT TRANSACTION;

        -- Devuelve el resultado final de la transacción al cliente
        SELECT @folio_cita AS folio_cita, 
               @referencia AS referencia_pago, 
               @metodo_pago AS metodo_pago, 
               @ahora AS fecha_pago;
    END TRY
    BEGIN CATCH
        -- Si ocurrió algún error durante la ejecución, revierte todos los cambios realizados en la transacción
        IF @@TRANCOUNT > 0 
            ROLLBACK TRANSACTION;

        -- Relanza el error para que sea capturado por la aplicación cliente
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   2. sp_ActualizarEstatusCitas  (Actualizar estatus cita y Cancelar por falta de pago)
   - Cita prepago: si pasan 8 horas sin pagar, la cita pasa a
     'Cancelada falta de pago' y se registra la cancelación.
   - Si ya transcurrió el día de una cita 'Pagada pendiente por atender',
     pasa a 'No acudio' y se registra en la bitácora del historial.
   La aplicación lo ejecuta cada minuto; también se puede correr a mano.
   --------------------------------------------------------------------- */
CREATE PROCEDURE dbo.sp_ActualizarEstatusCitas
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ahora DATETIME = GETDATE();
    DECLARE @hoy DATE = CONVERT(DATE, GETDATE());

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Falta de pago (8 horas)
        INSERT INTO dbo.CancelacionCita (folio_cita, tipo_cancelacion, aplica_politica, motivo, fecha_cancelacion, monto_devuelto)
        SELECT c.folio_cita, 'Falta de pago', 0, 'No se registró el pago en 8 horas.', @ahora, 0
        FROM dbo.Cita c
        WHERE c.estatus = 'Agendada pendiente de pago'
          AND DATEADD(hh, 8, c.fecha_solicitud) < @ahora;

        UPDATE dbo.Cita
        SET estatus = 'Cancelada falta de pago'
        WHERE estatus = 'Agendada pendiente de pago'
          AND DATEADD(hh, 8, fecha_solicitud) < @ahora;

        -- No acudió: ya pasó el día de la cita (id_usuario NULL = lo hizo el sistema)
        INSERT INTO dbo.BitacoraHistorialCita (id_usuario, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta,
                                               cedula_profesional, estatus_consulta, id_especialidad, id_consultorio)
        SELECT NULL, c.folio_cita, CONVERT(DATE, c.fecha_hora_inicio), DATEPART(hh, c.fecha_hora_inicio),
               c.id_paciente, NULL, c.cedula_profesional, 'No acudio', d.id_especialidad, d.id_consultorio
        FROM dbo.Cita c
        INNER JOIN dbo.Doctor d ON d.cedula_profesional = c.cedula_profesional
        WHERE c.estatus = 'Pagada pendiente por atender'
          AND CONVERT(DATE, c.fecha_hora_inicio) < @hoy;

        UPDATE dbo.Cita
        SET estatus = 'No acudio'
        WHERE estatus = 'Pagada pendiente por atender'
          AND CONVERT(DATE, fecha_hora_inicio) < @hoy;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   3. sp_GenerarReceta  (Generar una receta)
   Recibe el folio de la cita. Solo se habilita el día de la cita, para una
   cita pagada y por su propio doctor. Crea la receta (REC-000001, ...), deja
   la cita como 'Atendida' y la registra en la bitácora del historial.
   Los medicamentos se insertan después en DetalleReceta (uno por renglón),
   dentro de la misma transacción de la aplicación.
   --------------------------------------------------------------------- */
CREATE PROCEDURE dbo.sp_GenerarReceta
    @folio_cita     VARCHAR(30),
    @id_usuario     INT,
    @diagnostico    VARCHAR(1000),
    @observaciones  VARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ahora DATETIME = GETDATE();
    DECLARE @cedula_usuario VARCHAR(30);
    DECLARE @cedula VARCHAR(30);
    DECLARE @estatus VARCHAR(35);
    DECLARE @inicio DATETIME;
    DECLARE @n INT;
    DECLARE @folio_receta VARCHAR(30);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @cedula_usuario = cedula_profesional FROM dbo.Doctor WHERE id_usuario = @id_usuario;
        SELECT @cedula = cedula_profesional, @estatus = estatus, @inicio = fecha_hora_inicio
        FROM dbo.Cita WHERE folio_cita = @folio_cita;

        IF @estatus IS NULL
            THROW 50040, N'La cita no existe.', 1;
        IF @cedula_usuario IS NULL OR @cedula_usuario <> @cedula
            THROW 50041, N'Solo el doctor de la cita puede generar su receta.', 1;
        IF @estatus <> 'Pagada pendiente por atender'
            THROW 50042, N'Solo se genera receta para citas pagadas pendientes por atender.', 1;
        IF CONVERT(DATE, @inicio) <> CONVERT(DATE, @ahora)
            THROW 50043, N'La receta solo se puede generar el día de la cita.', 1;
        IF LEN(LTRIM(RTRIM(ISNULL(@diagnostico, '')))) = 0
            THROW 50044, N'Escribe el diagnóstico.', 1;

        SELECT @n = ISNULL(MAX(CONVERT(INT, REPLACE(folio_receta, 'REC-', ''))), 0) + 1 FROM dbo.Receta;
        SET @folio_receta = 'REC-' + RIGHT('000000' + CONVERT(VARCHAR(10), @n), 6);

        INSERT INTO dbo.Receta (folio_receta, folio_cita, fecha_emision, diagnostico, observaciones)
        VALUES (@folio_receta, @folio_cita, @ahora, LTRIM(RTRIM(@diagnostico)),
                ISNULL(NULLIF(LTRIM(RTRIM(@observaciones)), ''), 'Sin observaciones.'));

        UPDATE dbo.Cita SET estatus = 'Atendida' WHERE folio_cita = @folio_cita;

        INSERT INTO dbo.BitacoraHistorialCita (id_usuario, folio_cita, fecha_cita, hora_cita, id_paciente, folio_receta,
                                               cedula_profesional, estatus_consulta, id_especialidad, id_consultorio)
        SELECT @id_usuario, c.folio_cita, CONVERT(DATE, c.fecha_hora_inicio), DATEPART(hh, c.fecha_hora_inicio),
               c.id_paciente, @folio_receta, c.cedula_profesional, 'Atendida', d.id_especialidad, d.id_consultorio
        FROM dbo.Cita c
        INNER JOIN dbo.Doctor d ON d.cedula_profesional = c.cedula_profesional
        WHERE c.folio_cita = @folio_cita;

        COMMIT TRANSACTION;
        SELECT @folio_receta AS folio_receta;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ---------------------------------------------------------------------
   4. sp_AltaDoctor  (Dar de alta un doctor)
   Crea el usuario con rol Doctor y su registro en Doctor. El consultorio no
   puede estar ocupado por otro doctor en esa jornada.
   La baja la hace el trigger trg_Doctor_Delete: verifica que no tenga citas
   asignadas pendientes y no borra el usuario ni su historial.
   --------------------------------------------------------------------- */
CREATE PROCEDURE dbo.sp_AltaDoctor
    @nombre              VARCHAR(100),
    @apellido_paterno    VARCHAR(60),
    @apellido_materno    VARCHAR(60),
    @curp                VARCHAR(18),
    @sexo                VARCHAR(20),
    @fecha_nacimiento    DATE,
    @correo              VARCHAR(150),
    @telefono            VARCHAR(20),
    @nombre_usuario      VARCHAR(50),
    @contrasena_hash     VARCHAR(255),
    @cedula_profesional  VARCHAR(30),
    @id_especialidad     INT,
    @id_consultorio      INT,
    @hora_inicio         INT,
    @hora_fin            INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_usuario INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF LEN(LTRIM(RTRIM(ISNULL(@nombre, '')))) = 0 OR LEN(LTRIM(RTRIM(ISNULL(@apellido_paterno, '')))) = 0
           OR LEN(LTRIM(RTRIM(ISNULL(@correo, '')))) = 0 OR LEN(LTRIM(RTRIM(ISNULL(@nombre_usuario, '')))) = 0
           OR @fecha_nacimiento IS NULL OR LEN(ISNULL(@contrasena_hash, '')) = 0
            THROW 50050, N'Faltan datos obligatorios del doctor.', 1;
        IF LEN(LTRIM(RTRIM(ISNULL(@curp, '')))) <> 18
            THROW 50051, N'La CURP debe tener 18 caracteres.', 1;
        IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE nombre_usuario = @nombre_usuario OR correo = @correo OR curp = UPPER(@curp))
            THROW 50052, N'El usuario, el correo o la CURP ya están registrados.', 1;
        IF LEN(LTRIM(RTRIM(ISNULL(@cedula_profesional, '')))) = 0
           OR EXISTS (SELECT 1 FROM dbo.Doctor WHERE cedula_profesional = @cedula_profesional)
            THROW 50053, N'La cédula profesional está vacía o ya está registrada.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Especialidad WHERE id_especialidad = @id_especialidad AND activa = 1)
            THROW 50054, N'La especialidad no existe o está inactiva.', 1;
        IF @hora_inicio IS NULL OR @hora_fin IS NULL OR @hora_inicio < 0 OR @hora_fin > 24 OR @hora_fin <= @hora_inicio
            THROW 50055, N'La jornada no es válida.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Consultorio WHERE id_consultorio = @id_consultorio AND activo = 1)
            THROW 50056, N'El consultorio no existe o está inactivo.', 1;
        IF EXISTS (SELECT 1 FROM dbo.Doctor d INNER JOIN dbo.Usuario u ON u.id_usuario = d.id_usuario
                   WHERE d.id_consultorio = @id_consultorio AND u.activo = 1
                     AND d.hora_inicio_jornada < @hora_fin AND d.hora_fin_jornada > @hora_inicio)
            THROW 50057, N'El consultorio ya está ocupado por otro doctor en ese horario.', 1;

        INSERT INTO dbo.Usuario (nombre, apellido_paterno, apellido_materno, curp, sexo, fecha_nacimiento, direccion,
                                 correo, telefono, nombre_usuario, contrasena_hash, id_rol, activo, fecha_registro)
        SELECT @nombre, @apellido_paterno, NULLIF(@apellido_materno, ''), UPPER(@curp), NULLIF(@sexo, ''),
               @fecha_nacimiento, NULL, @correo, NULLIF(@telefono, ''), @nombre_usuario, @contrasena_hash,
               r.id_rol, 1, GETDATE()
        FROM dbo.Rol r WHERE r.nombre = 'Doctor';
        SET @id_usuario = SCOPE_IDENTITY();

        INSERT INTO dbo.Doctor (cedula_profesional, id_usuario, id_especialidad, id_consultorio,
                                hora_inicio_jornada, hora_fin_jornada)
        VALUES (@cedula_profesional, @id_usuario, @id_especialidad, @id_consultorio, @hora_inicio, @hora_fin);

        COMMIT TRANSACTION;
        SELECT @cedula_profesional AS cedula_profesional, @id_usuario AS id_usuario;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* Pruebas rápidas (descomentar y ejecutar):
EXEC dbo.sp_ActualizarEstatusCitas;
EXEC dbo.sp_PagarCita 'CIT-000024', 'Tarjeta', 33;   -- 33 = María Ruiz
SELECT folio_cita, estatus FROM dbo.Cita WHERE folio_cita IN ('CIT-000023', 'CIT-000024', 'CIT-000025');
*/
GO

/* #####################################################################
   6. TRIGGERS
   ##################################################################### */
/*
   TRIGGERS: uno de INSERT, uno de UPDATE y uno de DELETE.
   Los de INSERT y UPDATE llenan la bitácora de estatus de las citas.
*/

/* trg_Cita_Insert (INSERT): cada cita nueva se registra en BitacoraEstatusCita. */
CREATE TRIGGER dbo.trg_Cita_Insert
ON dbo.Cita
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.BitacoraEstatusCita (folio_cita, fecha_movimiento, estatus_cita, fecha_cita,
                                         id_especialidad, costo, politica_cancela, monto_devuelto)
    SELECT i.folio_cita, GETDATE(), i.estatus, i.fecha_hora_inicio, d.id_especialidad, e.costo_consulta, NULL, NULL
    FROM inserted i -- Tabla temporal, contiene todas las filas en dbo.Cita
    INNER JOIN dbo.Doctor d       ON d.cedula_profesional = i.cedula_profesional
    INNER JOIN dbo.Especialidad e ON e.id_especialidad = d.id_especialidad;
END;
GO

/* trg_Cita_Update (UPDATE): cada cambio de estatus de una cita se registra en
   BitacoraEstatusCita. Si es una cancelación, guarda también la política
   aplicada (fn_PorcentajeDevolucion) y el monto devuelto de CancelacionCita
   (la cancelación se inserta antes de cambiar el estatus). */
CREATE TRIGGER dbo.trg_Cita_Update
ON dbo.Cita
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.BitacoraEstatusCita (folio_cita, fecha_movimiento, estatus_cita, fecha_cita,
                                         id_especialidad, costo, politica_cancela, monto_devuelto)
    SELECT i.folio_cita, GETDATE(), i.estatus, i.fecha_hora_inicio, d.id_especialidad, e.costo_consulta,
           CASE WHEN i.estatus LIKE 'Cancelada%'
                THEN CONVERT(VARCHAR(10), ISNULL(dbo.fn_PorcentajeDevolucion(i.folio_cita, cc.tipo_cancelacion), 0)) + '%'
           END,
           CASE WHEN i.estatus LIKE 'Cancelada%' THEN ISNULL(cc.monto_devuelto, 0) END
    FROM inserted i
    INNER JOIN deleted dl            ON dl.folio_cita = i.folio_cita
    INNER JOIN dbo.Doctor d          ON d.cedula_profesional = i.cedula_profesional
    INNER JOIN dbo.Especialidad e    ON e.id_especialidad = d.id_especialidad
    LEFT JOIN dbo.CancelacionCita cc ON cc.folio_cita = i.folio_cita
    WHERE dl.estatus <> i.estatus;
END;
GO

/* trg_Doctor_Delete (DELETE): un doctor nunca se borra. Si alguien ejecuta
   DELETE sobre Doctor, se hace la baja lógica (usuario inactivo) para no
   perder su usuario ni su historial; si tiene citas pendientes, se rechaza. */
CREATE TRIGGER dbo.trg_Doctor_Delete
ON dbo.Doctor
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted dl
               INNER JOIN dbo.Cita c ON c.cedula_profesional = dl.cedula_profesional
               WHERE c.estatus IN ('Agendada pendiente de pago', 'Pagada pendiente por atender'))
        THROW 50061, N'No se puede dar de baja: el doctor tiene citas asignadas pendientes.', 1;

    UPDATE dbo.Usuario SET activo = 0 WHERE id_usuario IN (SELECT id_usuario FROM deleted);
END;
GO

/* Pruebas rápidas:
SELECT TOP 10 * FROM dbo.BitacoraEstatusCita ORDER BY id_bitacora DESC;  -- después de agendar o pagar
DELETE FROM dbo.Doctor WHERE cedula_profesional = '31398696';            -- tiene citas pendientes: error 50061
*/
GO

/*
-- ===== PROCEDIMIENTOS =====
-- 1. Pagar cita
EXEC dbo.sp_PagarCita '<folio>', '<Tarjeta | Efectivo | Transferencia>', <id_usuario del paciente>;

-- 2. Cancelar por falta de pago y marcar "no acudió"
EXEC dbo.sp_ActualizarEstatusCitas;

-- 3. Generar receta (la cita debe ser de hoy y estar pagada)
EXEC dbo.sp_GenerarReceta '<folio>', <id_usuario del doctor>, '<diagnóstico>', '<observaciones>';

-- 4. Alta de doctor
EXEC dbo.sp_AltaDoctor '<nombre>', '<ap. paterno>', '<ap. materno>', '<CURP>', '<sexo>', '<AAAA-MM-DD>',
     '<correo>', '<teléfono>', '<usuario>', '<hash>', '<cédula>', <id_especialidad>, <id_consultorio>, <hora inicio>, <hora fin>;

-- TRIGGERS
-- INSERT y UPDATE: agenda o paga una cita y revisa la bitácora
SELECT * FROM dbo.BitacoraEstatusCita WHERE folio_cita = '<folio>';

-- DELETE: con citas pendientes da error 50061; sin citas, el doctor queda inactivo
DELETE FROM dbo.Doctor WHERE cedula_profesional = '<cédula>';

-- FUNCIONES
SELECT dbo.fn_CalcularEdad(<id_paciente>);
SELECT dbo.fn_DoctorDisponible('<cédula>', '<AAAA-MM-DD HH:00>');
SELECT dbo.fn_PorcentajeDevolucion('<folio>', '<Paciente | Doctor>');
SELECT dbo.fn_TotalVenta(<id_venta>);

-- BITACORA 
SELECT * FROM BitacoraHistorialCita
SELECT * FROM BitacoraEstatusCita
*/