-- =====================================================================
-- CuidAgua - Consultas principales
-- =====================================================================
-- Las consultas que hace la API en cada pantalla, escritas en SQL para
-- revisarlas o probarlas a mano. Los valores de ejemplo usan los datos de
-- datos_prueba.sql. Las que modifican datos van dentro de BEGIN ... ROLLBACK
-- para que se puedan probar sin dejar cambios.
-- =====================================================================


-- =====================================================================
-- A. CATÁLOGOS (registro de cuentas y formularios)
-- =====================================================================

-- A1. Zonas                                   GET /api/zonas
SELECT id, nombre_zona
FROM zonas
ORDER BY id;

-- A2. Colonias con su zona                    GET /api/colonias
SELECT c.id, c.nombre AS colonia, z.id AS zona_id, z.nombre_zona AS zona
FROM colonias c
JOIN zonas z ON z.id = c.zona_id
ORDER BY c.nombre;


-- =====================================================================
-- B. USUARIOS
-- =====================================================================

-- B1. Usuario de la sesión por su id de Keycloak       GET /api/usuarios/me
SELECT u.id, u.nombre, u.correo, u.rol, c.nombre AS colonia
FROM usuarios u
LEFT JOIN colonias c ON c.id = u.colonia_id
WHERE u.keycloak_id = '6f1c2a10-0000-4000-8000-000000000004';

-- B2. Usuarios por rol (cuántos hay de cada tipo)
SELECT rol, COUNT(*) AS total
FROM usuarios
GROUP BY rol
ORDER BY rol;


-- =====================================================================
-- C. REPORTES - app del ciudadano
-- =====================================================================

-- C1. Registrar un reporte                    POST /api/reportes
--     Folio con la secuencia; la zona se toma de la colonia; primera fila del historial.
BEGIN;
WITH nuevo AS (
    INSERT INTO reportes (folio, usuario_id, zona_id, colonia_id, categoria, descripcion, ubicacion)
    SELECT 'CA-' || EXTRACT(YEAR FROM CURRENT_DATE)::int || '-' || LPAD(nextval('folio_reportes_seq')::text, 6, '0'),
           u.id, c.zona_id, c.id, 'fuga', 'Fuga en la banqueta', 'Calle Pino #40'
    FROM usuarios u, colonias c
    WHERE u.correo = 'maria@correo.mx' AND c.nombre = 'San Rafael'
    RETURNING id, folio, usuario_id, estado, prioridad, fecha_creacion
)
INSERT INTO historial_estados (reporte_id, estado_anterior, estado_nuevo, observacion, responsable_id)
SELECT id, NULL, 'pendiente', 'Reporte registrado', usuario_id FROM nuevo
RETURNING reporte_id, estado_nuevo;
ROLLBACK;

-- C2. Mis reportes (completos)                GET /api/reportes/mios
SELECT r.folio, r.categoria, r.descripcion, r.ubicacion, c.nombre AS colonia,
       z.nombre_zona AS zona, r.estado, r.prioridad, r.fecha_creacion
FROM reportes r
JOIN usuarios u      ON u.id = r.usuario_id
LEFT JOIN colonias c ON c.id = r.colonia_id
LEFT JOIN zonas z    ON z.id = r.zona_id
WHERE u.keycloak_id = '6f1c2a10-0000-4000-8000-000000000004'
ORDER BY r.fecha_creacion DESC;

-- C3. Consulta pública (anonimizada)          GET /api/reportes  (sin sesión)
--     No expone nombre, descripción, dirección, coordenadas ni evidencias.
SELECT r.id, r.folio, r.categoria, z.nombre_zona AS zona, c.nombre AS colonia,
       r.estado, r.prioridad, r.fecha_creacion
FROM reportes r
LEFT JOIN zonas z    ON z.id = r.zona_id
LEFT JOIN colonias c ON c.id = r.colonia_id
ORDER BY r.fecha_creacion DESC;

-- C4. Seguimiento de un reporte               GET /api/reportes/{id}/historial
SELECT h.estado_anterior, h.estado_nuevo, h.observacion, u.nombre AS responsable, h.fecha
FROM historial_estados h
LEFT JOIN usuarios u ON u.id = h.responsable_id
WHERE h.reporte_id = (SELECT id FROM reportes WHERE ubicacion = 'Calle Reforma #12')
ORDER BY h.fecha, h.id;


-- =====================================================================
-- D. REPORTES - panel del administrador
-- =====================================================================

-- D1. Lista completa con filtros opcionales   GET /api/reportes?estado=&categoria=&zonaId=
--     Cambia los valores de "filtro"; NULL = no filtrar por ese campo.
WITH filtro AS (
    SELECT CAST(NULL AS VARCHAR) AS estado, 'fuga'::VARCHAR AS categoria, CAST(NULL AS INT) AS zona_id
)
SELECT r.id, r.folio, u.nombre AS ciudadano, r.categoria, r.descripcion, r.ubicacion,
       c.nombre AS colonia, z.nombre_zona AS zona, r.estado, r.prioridad, r.fecha_creacion
FROM reportes r
CROSS JOIN filtro f
JOIN usuarios u      ON u.id = r.usuario_id
LEFT JOIN colonias c ON c.id = r.colonia_id
LEFT JOIN zonas z    ON z.id = r.zona_id
WHERE (f.estado    IS NULL OR r.estado    = f.estado)
  AND (f.categoria IS NULL OR r.categoria = f.categoria)
  AND (f.zona_id   IS NULL OR r.zona_id   = f.zona_id)
ORDER BY r.fecha_creacion DESC;

-- D2. Resumen para las tarjetas del panel     GET /api/reportes/resumen
SELECT COUNT(*)                                        AS total,
       COUNT(*) FILTER (WHERE estado = 'pendiente')    AS pendientes,
       COUNT(*) FILTER (WHERE estado = 'en_revision')  AS en_revision,
       COUNT(*) FILTER (WHERE estado = 'en_proceso')   AS en_proceso,
       COUNT(*) FILTER (WHERE estado = 'resuelto')     AS resueltos,
       COUNT(*) FILTER (WHERE estado = 'rechazado')    AS rechazados
FROM reportes;

-- D3. Reportes por categoría (incluye las que tienen 0)
SELECT cat.categoria, COUNT(r.id) AS total
FROM (VALUES ('fuga'), ('tuberia_danada'), ('falta_suministro'), ('baja_presion'),
             ('agua_turbia'), ('drenaje'), ('otro')) AS cat(categoria)
LEFT JOIN reportes r ON r.categoria = cat.categoria
GROUP BY cat.categoria
ORDER BY total DESC, cat.categoria;

-- D4. Reportes por zona y estado
SELECT z.nombre_zona AS zona, r.estado, COUNT(*) AS total
FROM reportes r
JOIN zonas z ON z.id = r.zona_id
GROUP BY z.nombre_zona, r.estado
ORDER BY z.nombre_zona, r.estado;

-- D5. Cambiar estado y prioridad              PATCH /api/reportes/{id}
--     Se guarda el cambio de estado en el historial.
BEGIN;
WITH antes AS (
    SELECT id, estado FROM reportes WHERE ubicacion = 'Privada Olivos #8' FOR UPDATE
), cambio AS (
    UPDATE reportes r
    SET estado = 'en_proceso', prioridad = 'alta', fecha_actualizacion = CURRENT_TIMESTAMP
    FROM antes
    WHERE r.id = antes.id
    RETURNING r.id, antes.estado AS estado_anterior, r.estado AS estado_nuevo
)
INSERT INTO historial_estados (reporte_id, estado_anterior, estado_nuevo, observacion, responsable_id)
SELECT id, estado_anterior, estado_nuevo, 'Cuadrilla en camino',
       (SELECT id FROM usuarios WHERE correo = 'admin@cuidagua.mx')
FROM cambio
RETURNING reporte_id, estado_anterior, estado_nuevo;
ROLLBACK;

-- D6. Reportes pendientes de alta prioridad más antiguos (para atender primero)
SELECT r.folio, r.categoria, r.ubicacion, c.nombre AS colonia,
       DATE_PART('day', CURRENT_TIMESTAMP - r.fecha_creacion)::int AS dias_abierto
FROM reportes r
LEFT JOIN colonias c ON c.id = r.colonia_id
WHERE r.estado IN ('pendiente', 'en_revision', 'en_proceso') AND r.prioridad = 'alta'
ORDER BY r.fecha_creacion;


-- =====================================================================
-- E. AVISOS DE SUMINISTRO
-- =====================================================================

-- E1. Avisos vigentes de una zona (y los generales)   GET /api/avisos?zonaId=&vigentes=true
--     Vigente = sin fecha de restablecimiento o que todavía no llega.
SELECT a.id, a.tipo, a.titulo, a.mensaje, a.horario, z.nombre_zona AS zona,
       c.nombre AS colonia, a.fecha_inicio, a.fecha_restablecimiento
FROM avisos a
LEFT JOIN zonas z    ON z.id = a.zona_id
LEFT JOIN colonias c ON c.id = a.colonia_id
WHERE (a.zona_id = (SELECT id FROM zonas WHERE nombre_zona = 'Zona Sur') OR a.zona_id IS NULL)
  AND (a.fecha_restablecimiento IS NULL OR a.fecha_restablecimiento > CURRENT_TIMESTAMP)
ORDER BY a.fecha_publicacion DESC;

-- E2. Todos los avisos con su autor (panel)   GET /api/avisos
SELECT a.id, a.tipo, a.titulo, COALESCE(z.nombre_zona, 'General') AS zona,
       u.nombre AS publicado_por, a.fecha_publicacion,
       (a.fecha_restablecimiento IS NULL OR a.fecha_restablecimiento > CURRENT_TIMESTAMP) AS vigente
FROM avisos a
JOIN usuarios u   ON u.id = a.creado_por_id
LEFT JOIN zonas z ON z.id = a.zona_id
ORDER BY a.fecha_publicacion DESC;

-- E3. Publicar un aviso (solo administrador)  POST /api/avisos
BEGIN;
INSERT INTO avisos (zona_id, colonia_id, titulo, mensaje, tipo, horario, creado_por_id)
SELECT c.zona_id, c.id, 'Corte en Jardines', 'Reparación de válvula principal.', 'corte',
       'Vie · 10:00 – 15:00', (SELECT id FROM usuarios WHERE correo = 'admin@cuidagua.mx')
FROM colonias c
WHERE c.nombre = 'Jardines'
RETURNING id, titulo, zona_id, colonia_id;
ROLLBACK;
