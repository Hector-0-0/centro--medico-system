-- ═════════════════════════════════════════════════════════════════════════
-- CENTRO MÉDICO UNI — Esquema de base de datos (SQL Server / T-SQL)
--
-- Solo estructura (DDL) + catálogo CIE-10. Los datos de prueba (usuarios,
-- doctores, citas de ejemplo…) viven en el sembrador de la aplicación:
--   backend/src/main/resources/init_db.sql
-- que es el origen autoritativo y se ejecuta solo al arrancar el backend.
-- Este archivo se deriva de él para consulta/documentación.
-- ═════════════════════════════════════════════════════════════════════════

-- Crear base de datos si no existe
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'centro_medico')
BEGIN
    CREATE DATABASE centro_medico;
END;
GO

USE centro_medico;
GO

-- ─────────────────────────────────────────────────────────────────────────
-- TABLAS
-- ─────────────────────────────────────────────────────────────────────────

IF OBJECT_ID('usuarios', 'U') IS NULL
CREATE TABLE usuarios (
    id        VARCHAR(10)  NOT NULL PRIMARY KEY,
    password  VARCHAR(100) NOT NULL,
    rol       VARCHAR(20)  NOT NULL
              CONSTRAINT chk_usuarios_rol
              CHECK (rol IN ('ESTUDIANTE','DOCTOR','ADMIN','FARMACIA')),
    eliminado BIT          NOT NULL DEFAULT 0
);
GO

IF OBJECT_ID('estudiantes', 'U') IS NULL
CREATE TABLE estudiantes (
    id_usuario VARCHAR(10)  NOT NULL PRIMARY KEY,
    nombre     VARCHAR(100) NOT NULL,
    edad       INT          NULL,
    carrera    VARCHAR(100) NULL,
    email      VARCHAR(100) NULL UNIQUE,
    CONSTRAINT fk_estudiantes_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuarios(id)
);
GO

IF OBJECT_ID('doctores', 'U') IS NULL
CREATE TABLE doctores (
    id_usuario   VARCHAR(10)  NOT NULL PRIMARY KEY,
    nombre       VARCHAR(100) NOT NULL,
    especialidad VARCHAR(100) NOT NULL,
    consultorio  VARCHAR(50)  NULL,
    activo       BIT          NOT NULL DEFAULT 1,
    CONSTRAINT fk_doctores_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuarios(id)
);
GO

IF OBJECT_ID('administradores', 'U') IS NULL
CREATE TABLE administradores (
    id_usuario VARCHAR(10)  NOT NULL PRIMARY KEY,
    nombre     VARCHAR(100) NOT NULL,
    CONSTRAINT fk_admin_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuarios(id)
);
GO

IF OBJECT_ID('farmacia_usuarios', 'U') IS NULL
CREATE TABLE farmacia_usuarios (
    id_usuario VARCHAR(10)  NOT NULL PRIMARY KEY,
    nombre     VARCHAR(100) NOT NULL,
    CONSTRAINT fk_farmacia_usuario
        FOREIGN KEY (id_usuario) REFERENCES usuarios(id)
);
GO

-- Rangos de disponibilidad del doctor
IF OBJECT_ID('disponibilidad_doctor', 'U') IS NULL
CREATE TABLE disponibilidad_doctor (
    id          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_doctor   VARCHAR(10)  NOT NULL,
    dia_semana  VARCHAR(20)  NOT NULL,
    hora_inicio VARCHAR(10)  NOT NULL,
    hora_fin    VARCHAR(10)  NOT NULL,
    eliminado   BIT          NOT NULL DEFAULT 0,
    CONSTRAINT uq_disponibilidad UNIQUE (id_doctor, dia_semana, hora_inicio, hora_fin),
    CONSTRAINT fk_disp_doctor
        FOREIGN KEY (id_doctor) REFERENCES doctores(id_usuario) ON DELETE CASCADE
);
GO

-- Slots de 30 minutos (snapshot de día/hora para historial inmune a cambios)
IF OBJECT_ID('slots_disponibilidad', 'U') IS NULL
CREATE TABLE slots_disponibilidad (
    id                 INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_disponibilidad  INT          NOT NULL,
    id_doctor          VARCHAR(10)  NOT NULL,
    dia_semana         VARCHAR(20)  NOT NULL,
    hora_inicio        VARCHAR(10)  NOT NULL,
    hora_fin           VARCHAR(10)  NOT NULL,
    disponible         BIT          NOT NULL DEFAULT 1,
    eliminado          BIT          NOT NULL DEFAULT 0,
    CONSTRAINT fk_slot_disp
        FOREIGN KEY (id_disponibilidad) REFERENCES disponibilidad_doctor(id),
    CONSTRAINT fk_slot_doctor
        FOREIGN KEY (id_doctor)         REFERENCES doctores(id_usuario)
);
GO

IF OBJECT_ID('medicamentos', 'U') IS NULL
CREATE TABLE medicamentos (
    id     VARCHAR(10)  NOT NULL PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    stock  INT          NOT NULL DEFAULT 0,
    tipo   VARCHAR(50)  NULL
);
GO

IF OBJECT_ID('citas', 'U') IS NULL
CREATE TABLE citas (
    id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_estudiante VARCHAR(10) NOT NULL,
    id_doctor     VARCHAR(10) NOT NULL,
    id_slot       INT         NOT NULL,
    motivo        VARCHAR(255) NULL,
    estado        VARCHAR(20)  NOT NULL DEFAULT 'PENDIENTE'
                  CONSTRAINT chk_citas_estado
                  CHECK (estado IN ('PENDIENTE','ATENDIDA','CANCELADA')),
    eliminado     BIT          NOT NULL DEFAULT 0,
    CONSTRAINT fk_citas_estudiante
        FOREIGN KEY (id_estudiante) REFERENCES estudiantes(id_usuario),
    CONSTRAINT fk_citas_doctor
        FOREIGN KEY (id_doctor)     REFERENCES doctores(id_usuario),
    CONSTRAINT fk_citas_slot
        FOREIGN KEY (id_slot)       REFERENCES slots_disponibilidad(id)
);
GO

IF OBJECT_ID('atencion_cita', 'U') IS NULL
CREATE TABLE atencion_cita (
    id             INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_cita        INT     NOT NULL UNIQUE,
    diagnostico    VARCHAR(MAX) NULL,
    comentarios    VARCHAR(MAX) NULL,
    fecha_atencion DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT fk_atencion_cita
        FOREIGN KEY (id_cita) REFERENCES citas(id)
);
GO

IF OBJECT_ID('recetas', 'U') IS NULL
CREATE TABLE recetas (
    id          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_atencion INT NOT NULL UNIQUE,
    estado      VARCHAR(20) NOT NULL DEFAULT 'PENDIENTE'
                CONSTRAINT chk_recetas_estado
                CHECK (estado IN ('PENDIENTE','ENTREGADA')),
    CONSTRAINT fk_receta_atencion
        FOREIGN KEY (id_atencion) REFERENCES atencion_cita(id)
);
GO

IF OBJECT_ID('receta_detalle', 'U') IS NULL
CREATE TABLE receta_detalle (
    id             INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_receta      INT         NOT NULL,
    id_medicamento VARCHAR(10) NOT NULL,
    dosis          VARCHAR(100) NULL,
    duracion       VARCHAR(50)  NULL,
    CONSTRAINT fk_detalle_receta
        FOREIGN KEY (id_receta)      REFERENCES recetas(id) ON DELETE CASCADE,
    CONSTRAINT fk_detalle_medicamento
        FOREIGN KEY (id_medicamento) REFERENCES medicamentos(id)
);
GO

-- ─────────────────────────────────────────────────────────────────────────
-- CATÁLOGO CIE-10 (códigos internacionales de enfermedades)
-- ─────────────────────────────────────────────────────────────────────────

IF OBJECT_ID('codigos_cie', 'U') IS NULL
CREATE TABLE codigos_cie (
    id          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    codigo      VARCHAR(10)  NOT NULL UNIQUE,
    descripcion VARCHAR(300) NOT NULL
);
GO

-- Tabla puente: 1 atención → N diagnósticos CIE
IF OBJECT_ID('atencion_diagnostico', 'U') IS NULL
CREATE TABLE atencion_diagnostico (
    id           INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_atencion  INT NOT NULL,
    id_cie       INT NOT NULL,
    observacion  VARCHAR(255) NULL,
    CONSTRAINT uq_atencion_cie UNIQUE (id_atencion, id_cie),
    CONSTRAINT fk_diag_atencion
        FOREIGN KEY (id_atencion) REFERENCES atencion_cita(id),
    CONSTRAINT fk_diag_cie
        FOREIGN KEY (id_cie)      REFERENCES codigos_cie(id)
);
GO

-- Seed de códigos CIE-10 más comunes para las especialidades del sistema
IF NOT EXISTS (SELECT 1 FROM codigos_cie WHERE codigo = 'E10')
BEGIN
    INSERT INTO codigos_cie (codigo, descripcion) VALUES
    -- Endocrinología
    ('E10', 'Diabetes mellitus tipo 1'),
    ('E11', 'Diabetes mellitus tipo 2'),
    ('E78', 'Hiperlipidemia mixta'),
    ('E03', 'Hipotiroidismo'),
    ('E66', 'Obesidad'),
    ('E04', 'Bocio nodular no tóxico'),
    ('E07', 'Trastornos de la glándula tiroides'),
    -- Odontología
    ('K02', 'Caries dental'),
    ('K04', 'Enfermedades de la pulpa y periapicales'),
    ('K05', 'Gingivitis y enfermedades periodontales'),
    ('K08', 'Trastornos de los dientes y estructuras de apoyo'),
    ('K01', 'Dientes incluidos e impactados'),
    ('K12', 'Estomatitis y lesiones relacionadas'),
    -- Cardiología
    ('I10', 'Hipertensión esencial (primaria)'),
    ('I11', 'Cardiopatía hipertensiva'),
    ('I20', 'Angina de pecho'),
    ('I25', 'Cardiopatía isquémica crónica'),
    ('I48', 'Fibrilación y aleteo auricular'),
    ('I50', 'Insuficiencia cardíaca'),
    ('I70', 'Aterosclerosis'),
    -- Radiología
    ('M81', 'Osteoporosis sin fractura patológica'),
    ('J90', 'Derrame pleural'),
    ('J91', 'Derrame pleural en afecciones clasificadas'),
    ('S22', 'Fractura de costilla(s) o esternón'),
    ('S42', 'Fractura del húmero'),
    -- Medicina general / otras
    ('J45', 'Asma'),
    ('J15', 'Neumonía bacteriana'),
    ('N39', 'Infección del tracto urinario'),
    ('M54', 'Dolor de espalda'),
    ('R51', 'Cefalea'),
    ('A09', 'Gastroenteritis de presunto origen infeccioso');
END;
GO

-- ─────────────────────────────────────────────────────────────────────────
-- MIGRACIONES (columnas/tablas añadidas — idempotentes, no rompen el desktop:
-- sus DAO leen por nombre de columna y los INSERT nombran columnas explícitas)
-- ─────────────────────────────────────────────────────────────────────────

-- (5) Fecha de nacimiento del estudiante (la edad se calcula a partir de ella).
--     Se conserva `edad` por compatibilidad con el desktop.
IF COL_LENGTH('estudiantes', 'fecha_nacimiento') IS NULL
    ALTER TABLE estudiantes ADD fecha_nacimiento DATE NULL;
GO

-- (15,19) Foto de perfil del estudiante (data URL base64).
IF COL_LENGTH('estudiantes', 'foto') IS NULL
    ALTER TABLE estudiantes ADD foto VARCHAR(MAX) NULL;
GO

-- DNI del paciente (8 dígitos). El código UNI (PK) NO es el DNI, por eso se guarda aparte.
IF COL_LENGTH('estudiantes', 'dni') IS NULL
    ALTER TABLE estudiantes ADD dni VARCHAR(8) NULL;
GO

-- Foto de perfil del médico (data URL base64).
IF COL_LENGTH('doctores', 'foto') IS NULL
    ALTER TABLE doctores ADD foto VARCHAR(MAX) NULL;
GO

-- Campos de "Mi Perfil" del paciente (datos editables por el propio estudiante).
IF COL_LENGTH('estudiantes', 'telefono') IS NULL
    ALTER TABLE estudiantes ADD telefono VARCHAR(20) NULL;
GO
IF COL_LENGTH('estudiantes', 'alergias') IS NULL
    ALTER TABLE estudiantes ADD alergias VARCHAR(255) NULL;
GO
IF COL_LENGTH('estudiantes', 'tipo_sangre') IS NULL
    ALTER TABLE estudiantes ADD tipo_sangre VARCHAR(5) NULL;
GO
IF COL_LENGTH('estudiantes', 'contacto_emergencia') IS NULL
    ALTER TABLE estudiantes ADD contacto_emergencia VARCHAR(150) NULL;
GO

-- Datos de contacto editables por el médico.
IF COL_LENGTH('doctores', 'telefono') IS NULL
    ALTER TABLE doctores ADD telefono VARCHAR(20) NULL;
GO
IF COL_LENGTH('doctores', 'email') IS NULL
    ALTER TABLE doctores ADD email VARCHAR(100) NULL;
GO

-- "Mi Perfil" de los empleados (admin y farmacia): foto y datos de contacto.
IF COL_LENGTH('administradores', 'foto') IS NULL
    ALTER TABLE administradores ADD foto VARCHAR(MAX) NULL;
GO
IF COL_LENGTH('administradores', 'telefono') IS NULL
    ALTER TABLE administradores ADD telefono VARCHAR(20) NULL;
GO
IF COL_LENGTH('administradores', 'email') IS NULL
    ALTER TABLE administradores ADD email VARCHAR(100) NULL;
GO
IF COL_LENGTH('farmacia_usuarios', 'foto') IS NULL
    ALTER TABLE farmacia_usuarios ADD foto VARCHAR(MAX) NULL;
GO
IF COL_LENGTH('farmacia_usuarios', 'telefono') IS NULL
    ALTER TABLE farmacia_usuarios ADD telefono VARCHAR(20) NULL;
GO
IF COL_LENGTH('farmacia_usuarios', 'email') IS NULL
    ALTER TABLE farmacia_usuarios ADD email VARCHAR(100) NULL;
GO

-- (26) Concentración del medicamento en miligramos.
IF COL_LENGTH('medicamentos', 'dosis_mg') IS NULL
    ALTER TABLE medicamentos ADD dosis_mg INT NULL;
GO

-- (24) Log de auditoría de movimientos de stock (entradas y salidas).
IF OBJECT_ID('movimientos_stock', 'U') IS NULL
CREATE TABLE movimientos_stock (
    id               INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    id_medicamento   VARCHAR(10)  NOT NULL,
    tipo_movimiento  VARCHAR(10)  NOT NULL
                     CONSTRAINT chk_mov_tipo
                     CHECK (tipo_movimiento IN ('ENTRADA','SALIDA')),
    cantidad         INT          NOT NULL,
    stock_resultante INT          NOT NULL,
    motivo           VARCHAR(255) NULL,
    usuario          VARCHAR(10)  NULL,
    fecha            DATETIME     NOT NULL DEFAULT GETDATE(),
    CONSTRAINT fk_mov_medicamento
        FOREIGN KEY (id_medicamento) REFERENCES medicamentos(id)
);
GO
