-- V3: datos que piden las pantallas de la app (app del ciudadano y panel del administrador).
-- Solo agrega tablas, columnas, valores permitidos e índices; no elimina datos de V1 ni de V2.
--
-- Resumen:
--   1. Catálogo de colonias (cada colonia pertenece a una zona).
--   2. Colonia del usuario (la elige al crear su cuenta).
--   3. Reportes: colonia, ubicación en texto y prioridad.
--   4. Nuevo estado "en_proceso" y nuevas categorías "agua_turbia" y "drenaje".
--   5. Avisos: colonia, horario en texto y fecha de restablecimiento opcional.

-- ------------------------------------------------------------------
-- 1. Colonias
-- ------------------------------------------------------------------
CREATE TABLE colonias (
    id      SERIAL PRIMARY KEY,
    nombre  VARCHAR(100) NOT NULL UNIQUE,
    zona_id INT          NOT NULL REFERENCES zonas(id)
);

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

CREATE INDEX idx_colonias_zona ON colonias (zona_id);

-- ------------------------------------------------------------------
-- 2. Colonia del usuario
-- ------------------------------------------------------------------
ALTER TABLE usuarios
    ADD COLUMN colonia_id INT REFERENCES colonias(id);

-- ------------------------------------------------------------------
-- 3. Reportes: colonia, ubicación en texto y prioridad
-- ------------------------------------------------------------------
ALTER TABLE reportes
    ADD COLUMN colonia_id INT          REFERENCES colonias(id),
    ADD COLUMN ubicacion  VARCHAR(255),
    ADD COLUMN prioridad  VARCHAR(10)  NOT NULL DEFAULT 'media',
    ADD CONSTRAINT ck_reportes_prioridad CHECK (prioridad IN ('baja', 'media', 'alta'));

-- ------------------------------------------------------------------
-- 4. Estado "en_proceso" y categorías "agua_turbia" y "drenaje"
-- ------------------------------------------------------------------
ALTER TABLE reportes
    DROP CONSTRAINT ck_reportes_estado,
    ADD CONSTRAINT ck_reportes_estado
        CHECK (estado IN ('pendiente', 'en_revision', 'en_proceso', 'resuelto', 'rechazado')),
    DROP CONSTRAINT ck_reportes_categoria,
    ADD CONSTRAINT ck_reportes_categoria
        CHECK (categoria IN ('fuga', 'tuberia_danada', 'falta_suministro', 'baja_presion',
                             'agua_turbia', 'drenaje', 'otro'));

ALTER TABLE historial_estados
    DROP CONSTRAINT ck_historial_estado_anterior,
    DROP CONSTRAINT ck_historial_estado_nuevo,
    ADD CONSTRAINT ck_historial_estado_anterior
        CHECK (estado_anterior IS NULL
               OR estado_anterior IN ('pendiente', 'en_revision', 'en_proceso', 'resuelto', 'rechazado')),
    ADD CONSTRAINT ck_historial_estado_nuevo
        CHECK (estado_nuevo IN ('pendiente', 'en_revision', 'en_proceso', 'resuelto', 'rechazado'));

-- ------------------------------------------------------------------
-- 5. Avisos: colonia, horario en texto y fecha de restablecimiento opcional
-- ------------------------------------------------------------------
-- El panel publica avisos con un horario escrito a mano (ej. "Jue 20 nov · 08:00 – 14:00").
-- Si no hay fecha de restablecimiento, el aviso se considera vigente hasta que se elimine.
ALTER TABLE avisos
    ADD COLUMN colonia_id INT          REFERENCES colonias(id),
    ADD COLUMN horario    VARCHAR(100),
    ALTER COLUMN fecha_restablecimiento DROP NOT NULL;

-- ------------------------------------------------------------------
-- 6. Índices
-- ------------------------------------------------------------------
CREATE INDEX idx_usuarios_colonia  ON usuarios (colonia_id);
CREATE INDEX idx_reportes_colonia  ON reportes (colonia_id);
CREATE INDEX idx_reportes_prioridad ON reportes (prioridad);
CREATE INDEX idx_avisos_colonia    ON avisos (colonia_id);
