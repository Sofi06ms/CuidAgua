-- =====================================================================
-- CuidAgua - Esquema completo de la base de datos (PostgreSQL 16)
-- =====================================================================
-- Este script crea, en una base VACÍA, el mismo esquema que construye la API
-- con sus migraciones Flyway (backend/src/main/resources/db/migration):
--   V1  esquema base (usuarios, zonas, reportes, evidencias, historial, asignaciones, avisos)
--   V2  ajustes para la API (Keycloak, tipos y vigencia de avisos, catálogos, folio)
--   V3  datos que piden las pantallas de la app (colonias, prioridad, en_proceso, horario)
--
-- Fuente de verdad: las migraciones Flyway. La API NO usa este archivo; crea sus
-- tablas sola al arrancar. Este script sirve para revisar el diseño, levantar la base
-- por separado (docker-compose.yml de la raíz) y para la entrega de base de datos.
-- Si cambia una migración, hay que actualizar este archivo igual.
--
-- Uso:  psql -U cuidagua -d cuidagua -f database/cuidagua_db.sql
-- Después, opcional:  database/datos_prueba.sql
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- 1. CATÁLOGOS: zonas y colonias
-- ---------------------------------------------------------------------
-- Zonas en que se divide el servicio de agua.
CREATE TABLE zonas (
    id          SERIAL PRIMARY KEY,
    nombre_zona VARCHAR(100) NOT NULL
);

-- Colonias; cada una pertenece a una zona (V3).
CREATE TABLE colonias (
    id      SERIAL PRIMARY KEY,
    nombre  VARCHAR(100) NOT NULL UNIQUE,
    zona_id INT          NOT NULL REFERENCES zonas(id)
);

-- ---------------------------------------------------------------------
-- 2. USUARIOS
-- ---------------------------------------------------------------------
-- El inicio de sesión lo hace Keycloak. keycloak_id guarda el "sub" del token.
-- credencial_hash guarda el texto fijo 'KEYCLOAK' (no es una contraseña).
CREATE TABLE usuarios (
    id              SERIAL PRIMARY KEY,
    nombre          VARCHAR(100) NOT NULL,
    correo          VARCHAR(150) UNIQUE NOT NULL,
    credencial_hash VARCHAR(255) NOT NULL,
    rol             VARCHAR(20)  NOT NULL CHECK (rol IN ('ciudadano', 'personal', 'administrador')),
    fecha_registro  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    keycloak_id     VARCHAR(64) UNIQUE,                    -- V2
    colonia_id      INT REFERENCES colonias(id)            -- V3
);

-- ---------------------------------------------------------------------
-- 3. REPORTES (incidencias que envía la ciudadanía)
-- ---------------------------------------------------------------------
-- Folio: CA-<año>-<consecutivo de 6 dígitos>, ej. CA-2026-000001 (V2).
CREATE SEQUENCE folio_reportes_seq START WITH 1 INCREMENT BY 1;

CREATE TABLE reportes (
    id                  SERIAL PRIMARY KEY,
    folio               VARCHAR(20) UNIQUE NOT NULL,
    usuario_id          INT NOT NULL REFERENCES usuarios(id),
    zona_id             INT REFERENCES zonas(id),
    categoria           VARCHAR(50) NOT NULL,
    descripcion         TEXT NOT NULL,
    latitud             DECIMAL(10, 8),
    longitud            DECIMAL(11, 8),
    estado              VARCHAR(30) DEFAULT 'pendiente',
    fecha_creacion      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    colonia_id          INT REFERENCES colonias(id),       -- V3
    ubicacion           VARCHAR(255),                      -- V3: dirección escrita
    prioridad           VARCHAR(10) NOT NULL DEFAULT 'media', -- V3
    CONSTRAINT ck_reportes_estado
        CHECK (estado IN ('pendiente', 'en_revision', 'en_proceso', 'resuelto', 'rechazado')),
    CONSTRAINT ck_reportes_categoria
        CHECK (categoria IN ('fuga', 'tuberia_danada', 'falta_suministro', 'baja_presion',
                             'agua_turbia', 'drenaje', 'otro')),
    CONSTRAINT ck_reportes_latitud
        CHECK (latitud IS NULL OR latitud BETWEEN -90 AND 90),
    CONSTRAINT ck_reportes_longitud
        CHECK (longitud IS NULL OR longitud BETWEEN -180 AND 180),
    CONSTRAINT ck_reportes_prioridad
        CHECK (prioridad IN ('baja', 'media', 'alta'))
);

-- Fotos o archivos de evidencia de un reporte.
CREATE TABLE evidencias (
    id          SERIAL PRIMARY KEY,
    reporte_id  INT NOT NULL REFERENCES reportes(id),
    url_archivo VARCHAR(255) NOT NULL,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Cada cambio de estado de un reporte (la primera fila es el registro del reporte).
CREATE TABLE historial_estados (
    id              SERIAL PRIMARY KEY,
    reporte_id      INT NOT NULL REFERENCES reportes(id),
    estado_anterior VARCHAR(30),
    estado_nuevo    VARCHAR(30) NOT NULL,
    observacion     TEXT,
    responsable_id  INT REFERENCES usuarios(id),
    fecha           TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_historial_estado_anterior
        CHECK (estado_anterior IS NULL
               OR estado_anterior IN ('pendiente', 'en_revision', 'en_proceso', 'resuelto', 'rechazado')),
    CONSTRAINT ck_historial_estado_nuevo
        CHECK (estado_nuevo IN ('pendiente', 'en_revision', 'en_proceso', 'resuelto', 'rechazado'))
);

-- Personal asignado para atender un reporte.
CREATE TABLE asignaciones (
    id               SERIAL PRIMARY KEY,
    reporte_id       INT NOT NULL REFERENCES reportes(id),
    responsable_id   INT NOT NULL REFERENCES usuarios(id),
    fecha_asignacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------------------
-- 4. AVISOS DE SUMINISTRO (cortes, mantenimiento, restablecimiento...)
-- ---------------------------------------------------------------------
-- Sin zona = aviso general. Sin fecha de restablecimiento = vigente hasta que se elimine.
CREATE TABLE avisos (
    id                     SERIAL PRIMARY KEY,
    zona_id                INT REFERENCES zonas(id) ON DELETE CASCADE,
    titulo                 VARCHAR(150) NOT NULL,
    mensaje                TEXT NOT NULL,
    fecha_publicacion      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    tipo                   VARCHAR(30) NOT NULL,                     -- V2
    fecha_inicio           TIMESTAMP,                                -- V2
    fecha_restablecimiento TIMESTAMP,                                -- V2 (opcional desde V3)
    creado_por_id          INT NOT NULL REFERENCES usuarios(id),     -- V2
    fecha_actualizacion    TIMESTAMP,                                -- V2
    colonia_id             INT REFERENCES colonias(id),              -- V3
    horario                VARCHAR(100),                             -- V3: horario escrito
    CONSTRAINT ck_avisos_tipo
        CHECK (tipo IN ('corte', 'restablecimiento', 'mantenimiento', 'baja_presion')),
    CONSTRAINT ck_avisos_fechas
        CHECK (fecha_inicio IS NULL OR fecha_inicio < fecha_restablecimiento)
);

-- ---------------------------------------------------------------------
-- 5. ÍNDICES (para los filtros y búsquedas de la API)
-- ---------------------------------------------------------------------
CREATE INDEX idx_colonias_zona                  ON colonias (zona_id);
CREATE INDEX idx_usuarios_colonia               ON usuarios (colonia_id);
CREATE INDEX idx_reportes_usuario               ON reportes (usuario_id);
CREATE INDEX idx_reportes_zona                  ON reportes (zona_id);
CREATE INDEX idx_reportes_colonia               ON reportes (colonia_id);
CREATE INDEX idx_reportes_estado                ON reportes (estado);
CREATE INDEX idx_reportes_categoria             ON reportes (categoria);
CREATE INDEX idx_reportes_prioridad             ON reportes (prioridad);
CREATE INDEX idx_reportes_fecha_creacion        ON reportes (fecha_creacion DESC);
CREATE INDEX idx_evidencias_reporte             ON evidencias (reporte_id);
CREATE INDEX idx_historial_reporte              ON historial_estados (reporte_id);
CREATE INDEX idx_asignaciones_reporte           ON asignaciones (reporte_id);
CREATE INDEX idx_avisos_zona                    ON avisos (zona_id);
CREATE INDEX idx_avisos_colonia                 ON avisos (colonia_id);
CREATE INDEX idx_avisos_tipo                    ON avisos (tipo);
CREATE INDEX idx_avisos_fecha_restablecimiento  ON avisos (fecha_restablecimiento);
CREATE INDEX idx_avisos_creado_por              ON avisos (creado_por_id);

-- ---------------------------------------------------------------------
-- 6. DATOS DE CATÁLOGO (los mismos que cargan V1 y V3)
-- ---------------------------------------------------------------------
INSERT INTO zonas (nombre_zona) VALUES
    ('Zona Norte'), ('Zona Centro'), ('Zona Sur');

INSERT INTO colonias (nombre, zona_id)
SELECT c.nombre, z.id
FROM (VALUES
          ('Centro',     'Zona Centro'),
          ('Las Flores', 'Zona Norte'),
          ('Del Valle',  'Zona Norte'),
          ('San Rafael', 'Zona Sur'),
          ('Jardines',   'Zona Sur')
     ) AS c(nombre, zona)
JOIN zonas z ON z.nombre_zona = c.zona;

COMMIT;
