-- =====================================================================
-- CuidAgua - Datos de prueba
-- =====================================================================
-- Ejecutar DESPUÉS de cuidagua_db.sql, sobre una base recién creada:
--   psql -U cuidagua -d cuidagua -f database/datos_prueba.sql
--
-- Los usuarios usan los mismos ids de Keycloak que el realm de desarrollo
-- (backend/keycloak/realm-cuidagua.json), así el login de la app los reconoce.
-- credencial_hash = 'KEYCLOAK': la contraseña la guarda Keycloak, no esta base.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- 1. Usuarios (uno por rol + los usuarios de demo de la app)
-- ---------------------------------------------------------------------
INSERT INTO usuarios (nombre, correo, credencial_hash, rol, keycloak_id, colonia_id) VALUES
    ('Carla Ciudadana',      'ciudadano1@cuidagua.local', 'KEYCLOAK', 'ciudadano',
        '6f1c2a10-0000-4000-8000-000000000001', (SELECT id FROM colonias WHERE nombre = 'Centro')),
    ('Pedro Personal',       'personal1@cuidagua.local',  'KEYCLOAK', 'personal',
        '6f1c2a10-0000-4000-8000-000000000002', NULL),
    ('Andrés Administrador', 'admin1@cuidagua.local',     'KEYCLOAK', 'administrador',
        '6f1c2a10-0000-4000-8000-000000000003', NULL),
    ('María González',       'maria@correo.mx',           'KEYCLOAK', 'ciudadano',
        '6f1c2a10-0000-4000-8000-000000000004', (SELECT id FROM colonias WHERE nombre = 'San Rafael')),
    ('Laura Méndez',         'admin@cuidagua.mx',         'KEYCLOAK', 'administrador',
        '6f1c2a10-0000-4000-8000-000000000005', NULL);

-- ---------------------------------------------------------------------
-- 2. Reportes
-- ---------------------------------------------------------------------
-- El folio usa la misma secuencia que la API: CA-<año>-<consecutivo>.
-- La zona se toma de la colonia, como hace la API.
INSERT INTO reportes (folio, usuario_id, zona_id, colonia_id, categoria, descripcion,
                      ubicacion, latitud, longitud, estado, prioridad, fecha_creacion, fecha_actualizacion)
SELECT 'CA-' || EXTRACT(YEAR FROM CURRENT_DATE)::int || '-' || LPAD(nextval('folio_reportes_seq')::text, 6, '0'),
       u.id, c.zona_id, c.id, r.categoria, r.descripcion, r.ubicacion, r.latitud, r.longitud,
       r.estado, r.prioridad,
       CURRENT_TIMESTAMP - r.hace, CURRENT_TIMESTAMP - r.hace + r.actualizado
FROM (VALUES
    (1, 'maria@correo.mx',           'San Rafael', 'fuga',             'Fuga de agua frente a la tienda, corre por la banqueta.',
        'Calle Pino #33',           20.17012000, -98.06010000, 'pendiente',   'alta',  INTERVAL '5 days', INTERVAL '0'),
    (2, 'maria@correo.mx',           'San Rafael', 'agua_turbia',      'El agua sale de color café desde la mañana.',
        'Calle Pino #33',           NULL,        NULL,         'en_revision', 'media', INTERVAL '4 days', INTERVAL '1 day'),
    (3, 'ciudadano1@cuidagua.local', 'Centro',     'tuberia_danada',   'Tubería rota en la esquina del mercado.',
        'Av. Hidalgo y 5 de Mayo',  20.17654321, -98.05350000, 'en_proceso',  'alta',  INTERVAL '3 days', INTERVAL '1 day'),
    (4, 'ciudadano1@cuidagua.local', 'Centro',     'baja_presion',     'Muy poca presión en las mañanas.',
        'Calle Reforma #12',        NULL,        NULL,         'resuelto',    'baja',  INTERVAL '10 days', INTERVAL '3 days'),
    (5, 'maria@correo.mx',           'Jardines',   'falta_suministro', 'Sin agua desde ayer en toda la cuadra.',
        'Privada Olivos #8',        NULL,        NULL,         'pendiente',   'alta',  INTERVAL '1 day', INTERVAL '0'),
    (6, 'ciudadano1@cuidagua.local', 'Las Flores', 'drenaje',          'Coladera tapada, se encharca cuando llueve.',
        'Calle Rosas #45',          NULL,        NULL,         'rechazado',   'baja',  INTERVAL '8 days', INTERVAL '2 days'),
    (7, 'maria@correo.mx',           'Del Valle',  'otro',             'Medidor dañado frente a la escuela.',
        'Calle Fresno s/n',         NULL,        NULL,         'pendiente',   'media', INTERVAL '2 hours', INTERVAL '0')
) AS r(orden, correo, colonia, categoria, descripcion, ubicacion, latitud, longitud, estado, prioridad, hace, actualizado)
JOIN usuarios u ON u.correo = r.correo
JOIN colonias c ON c.nombre = r.colonia
ORDER BY r.orden;

-- ---------------------------------------------------------------------
-- 3. Historial de estados
-- ---------------------------------------------------------------------
-- Primera fila de cada reporte: su registro (sin estado anterior), como hace la API.
INSERT INTO historial_estados (reporte_id, estado_anterior, estado_nuevo, observacion, responsable_id, fecha)
SELECT id, NULL, 'pendiente', 'Reporte registrado', usuario_id, fecha_creacion
FROM reportes
ORDER BY id;

-- Cambios hechos por el personal o el administrador.
INSERT INTO historial_estados (reporte_id, estado_anterior, estado_nuevo, observacion, responsable_id, fecha)
SELECT r.id, h.anterior, h.nuevo, h.observacion, u.id, r.fecha_creacion + h.despues
FROM (VALUES
    ('Calle Pino #33',          'agua_turbia',    'pendiente',   'en_revision', 'Se revisa la calidad del agua en la zona.', 'personal1@cuidagua.local', INTERVAL '1 day'),
    ('Av. Hidalgo y 5 de Mayo', 'tuberia_danada', 'pendiente',   'en_proceso',  'Cuadrilla asignada para reparar la tubería.', 'admin@cuidagua.mx',       INTERVAL '1 day'),
    ('Calle Reforma #12',       'baja_presion',   'pendiente',   'en_revision', 'Se programa revisión de la red.',           'personal1@cuidagua.local', INTERVAL '2 days'),
    ('Calle Reforma #12',       'baja_presion',   'en_revision', 'resuelto',    'Se ajustó la válvula del sector.',          'personal1@cuidagua.local', INTERVAL '7 days'),
    ('Calle Rosas #45',         'drenaje',        'pendiente',   'rechazado',   'Corresponde a obras públicas, no al servicio de agua.', 'admin@cuidagua.mx', INTERVAL '6 days')
) AS h(ubicacion, categoria, anterior, nuevo, observacion, correo, despues)
JOIN reportes r ON r.ubicacion = h.ubicacion AND r.categoria = h.categoria
JOIN usuarios u ON u.correo = h.correo
ORDER BY r.id, h.despues;

-- ---------------------------------------------------------------------
-- 4. Asignaciones y evidencias
-- ---------------------------------------------------------------------
INSERT INTO asignaciones (reporte_id, responsable_id)
SELECT r.id, (SELECT id FROM usuarios WHERE correo = 'personal1@cuidagua.local')
FROM reportes r
WHERE r.estado IN ('en_revision', 'en_proceso');

INSERT INTO evidencias (reporte_id, url_archivo)
SELECT r.id, e.url
FROM (VALUES
    ('Calle Pino #33',          'fuga',           'https://ejemplo.cuidagua.mx/evidencias/fuga-pino-33.jpg'),
    ('Av. Hidalgo y 5 de Mayo', 'tuberia_danada', 'https://ejemplo.cuidagua.mx/evidencias/tuberia-hidalgo.jpg')
) AS e(ubicacion, categoria, url)
JOIN reportes r ON r.ubicacion = e.ubicacion AND r.categoria = e.categoria;

-- ---------------------------------------------------------------------
-- 5. Avisos de suministro
-- ---------------------------------------------------------------------
INSERT INTO avisos (zona_id, colonia_id, titulo, mensaje, tipo, horario,
                    fecha_inicio, fecha_restablecimiento, creado_por_id)
SELECT z.id, c.id, a.titulo, a.mensaje, a.tipo, a.horario,
       a.inicio, a.fin, (SELECT id FROM usuarios WHERE correo = 'admin@cuidagua.mx')
FROM (VALUES
    (1, 'Zona Sur',    'San Rafael', 'Corte programado en San Rafael',
        'Se suspenderá el servicio por cambio de tubería en la calle Pino.', 'corte',
        'Jue · 08:00 – 14:00', CURRENT_TIMESTAMP + INTERVAL '1 day', CURRENT_TIMESTAMP + INTERVAL '1 day 6 hours'),
    (2, 'Zona Centro', 'Centro',     'Mantenimiento de la red del Centro',
        'Trabajos de mantenimiento; puede haber baja presión.', 'mantenimiento',
        'Toda la semana · 09:00 – 13:00', NULL, NULL),
    (3, 'Zona Norte',  NULL,         'Baja presión en Zona Norte',
        'Se espera baja presión por alta demanda en horas pico.', 'baja_presion',
        'Diario · 18:00 – 21:00', NULL, CURRENT_TIMESTAMP + INTERVAL '3 days'),
    (4, NULL,          NULL,         'Servicio restablecido',
        'Se restableció el servicio en todas las zonas tras el corte de ayer.', 'restablecimiento',
        NULL, CURRENT_TIMESTAMP - INTERVAL '2 days', CURRENT_TIMESTAMP - INTERVAL '1 day')
) AS a(orden, zona, colonia, titulo, mensaje, tipo, horario, inicio, fin)
LEFT JOIN zonas z    ON z.nombre_zona = a.zona
LEFT JOIN colonias c ON c.nombre = a.colonia
ORDER BY a.orden;

COMMIT;
