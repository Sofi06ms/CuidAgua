#!/usr/bin/env bash
# =====================================================================
# CuidAgua - Validación de la base de datos
# =====================================================================
# Comprueba, en bases de datos de PRUEBA, que:
#   1. database/cuidagua_db.sql crea el mismo esquema que las migraciones
#      Flyway V1 -> V2 -> V3 (tablas, columnas, tipos, valores por defecto,
#      restricciones, claves foráneas, índices, secuencias y catálogos).
#   2. database/datos_prueba.sql carga sin errores.
#   3. database/consultas.sql corre sin errores y las consultas que
#      modifican datos (BEGIN ... ROLLBACK) no dejan cambios.
#
# Crea y borra sus propias bases (val_flyway, val_script, val_datos).
# NO toca la base de la API ni los volúmenes de Docker.
#
# Uso:  bash validar_bd.sh <carpeta de migraciones> <carpeta database>
# Conexión: variables estándar de PostgreSQL (PGHOST, PGUSER, PGPASSWORD...).
# =====================================================================
set -euo pipefail

MIGRACIONES="${1:?Falta la carpeta de migraciones Flyway}"
DATABASE="${2:?Falta la carpeta database}"
PSQL=(psql -X -q -v ON_ERROR_STOP=1 --no-psqlrc)
export PGOPTIONS="${PGOPTIONS:-} -c client_min_messages=warning"
FALLAS=0

ok()    { echo "  [OK]    $*"; }
falla() { echo "  [FALLA] $*"; FALLAS=$((FALLAS + 1)); }

recrear() {
    "${PSQL[@]}" -d postgres -c "DROP DATABASE IF EXISTS $1" -c "CREATE DATABASE $1" >/dev/null
}

# Volcado del esquema sin comentarios, líneas vacías ni la línea aleatoria \restrict
esquema() {
    pg_dump --schema-only --no-owner --no-privileges -d "$1" \
        | grep -v '^--' | grep -v '^$' | grep -v '^\\\(un\)\?restrict'
}

# Inventario de un tipo de objeto, para comparar y contar
inventario() {
    local base="$1" consulta="$2"
    "${PSQL[@]}" -d "$base" -At -F ' | ' -c "$consulta"
}

declare -A CONSULTAS=(
    [tablas]="SELECT table_name FROM information_schema.tables
              WHERE table_schema='public' AND table_type='BASE TABLE' ORDER BY 1"
    [columnas]="SELECT table_name, column_name, data_type,
                       COALESCE(character_maximum_length::text, ''),
                       COALESCE(numeric_precision::text, '') || ',' || COALESCE(numeric_scale::text, ''),
                       is_nullable, COALESCE(column_default, '')
                FROM information_schema.columns WHERE table_schema='public' ORDER BY 1, 2"
    [restricciones]="SELECT conrelid::regclass::text, conname, contype, pg_get_constraintdef(oid)
                     FROM pg_constraint WHERE connamespace='public'::regnamespace ORDER BY 1, 2"
    [llaves_foraneas]="SELECT conrelid::regclass::text, conname, pg_get_constraintdef(oid)
                       FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='f' ORDER BY 1, 2"
    [indices]="SELECT tablename, indexname, indexdef FROM pg_indexes WHERE schemaname='public' ORDER BY 1, 2"
    [secuencias]="SELECT sequencename, data_type, start_value, increment_by FROM pg_sequences
                  WHERE schemaname='public' ORDER BY 1"
    [catalogo_zonas]="SELECT id, nombre_zona FROM zonas ORDER BY id"
    [catalogo_colonias]="SELECT c.nombre, z.nombre_zona FROM colonias c JOIN zonas z ON z.id = c.zona_id ORDER BY 1"
)
ORDEN=(tablas columnas restricciones llaves_foraneas indices secuencias catalogo_zonas catalogo_colonias)

CONTEO="SELECT 'usuarios', COUNT(*) FROM usuarios UNION ALL SELECT 'zonas', COUNT(*) FROM zonas
        UNION ALL SELECT 'colonias', COUNT(*) FROM colonias UNION ALL SELECT 'reportes', COUNT(*) FROM reportes
        UNION ALL SELECT 'evidencias', COUNT(*) FROM evidencias UNION ALL SELECT 'historial_estados', COUNT(*) FROM historial_estados
        UNION ALL SELECT 'asignaciones', COUNT(*) FROM asignaciones UNION ALL SELECT 'avisos', COUNT(*) FROM avisos"

echo "== Versiones"
echo "  Servidor: $("${PSQL[@]}" -d postgres -At -c 'SHOW server_version')"
echo "  $(psql --version)"
echo "  $(pg_dump --version)"

# ---------------------------------------------------------------------
echo "== 1. Esquema: Flyway V1 -> V2 -> V3  vs  cuidagua_db.sql"
recrear val_flyway
recrear val_script
for archivo in $(ls "$MIGRACIONES"/V*__*.sql | sort -V); do
    "${PSQL[@]}" -d val_flyway -f "$archivo" >/dev/null
    echo "  aplicada en val_flyway: $(basename "$archivo")"
done
"${PSQL[@]}" -d val_script -f "$DATABASE/cuidagua_db.sql" >/dev/null
echo "  aplicado en val_script: cuidagua_db.sql"

for tipo in "${ORDEN[@]}"; do
    a=$(inventario val_flyway "${CONSULTAS[$tipo]}")
    b=$(inventario val_script "${CONSULTAS[$tipo]}")
    n=$(printf '%s\n' "$a" | grep -c . || true)
    if [ "$a" == "$b" ]; then ok "$tipo: iguales ($n)"; else
        falla "$tipo: diferentes"; diff <(echo "$a") <(echo "$b") || true; fi
done

if diff <(esquema val_flyway) <(esquema val_script) >/tmp/diferencias_esquema.txt; then
    ok "pg_dump --schema-only: idéntico"
else
    falla "pg_dump --schema-only: hay diferencias"; cat /tmp/diferencias_esquema.txt
fi

# ---------------------------------------------------------------------
echo "== 2. Datos de prueba (base independiente val_datos)"
recrear val_datos
"${PSQL[@]}" -d val_datos -f "$DATABASE/cuidagua_db.sql" >/dev/null
if "${PSQL[@]}" -d val_datos -f "$DATABASE/datos_prueba.sql" >/dev/null; then
    ok "datos_prueba.sql cargó sin errores"
else
    falla "datos_prueba.sql tuvo errores"
fi
antes=$(inventario val_datos "$CONTEO")
echo "$antes" | sed 's/^/          /'

# ---------------------------------------------------------------------
echo "== 3. Consultas"
if "${PSQL[@]}" -d val_datos -f "$DATABASE/consultas.sql" >/dev/null; then
    ok "consultas.sql corrió sin errores ($(grep -c '^-- [A-E][0-9]' "$DATABASE/consultas.sql") consultas)"
else
    falla "consultas.sql tuvo errores"
fi
despues=$(inventario val_datos "$CONTEO")
if [ "$antes" == "$despues" ]; then
    ok "las consultas con BEGIN ... ROLLBACK no dejaron cambios (conteos iguales)"
else
    falla "los conteos cambiaron después de consultas.sql"; diff <(echo "$antes") <(echo "$despues") || true
fi

# ---------------------------------------------------------------------
"${PSQL[@]}" -d postgres -c "DROP DATABASE val_flyway" -c "DROP DATABASE val_script" -c "DROP DATABASE val_datos" >/dev/null
echo "== Bases de prueba eliminadas (val_flyway, val_script, val_datos)"

if [ "$FALLAS" -eq 0 ]; then
    echo "RESULTADO: VALIDACIÓN EXITOSA"
else
    echo "RESULTADO: $FALLAS FALLA(S)"
    exit 1
fi
