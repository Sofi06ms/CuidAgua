# Base de datos de CuidAgua

PostgreSQL 16. Aquí está todo lo de la base de datos del proyecto: el esquema completo, datos de prueba, las consultas que usa la API, el diagrama y cómo respaldar.

| Archivo | Qué tiene |
|---|---|
| [`cuidagua_db.sql`](cuidagua_db.sql) | Esquema completo: 8 tablas, restricciones, índices, secuencia del folio y catálogos (zonas y colonias). |
| [`datos_prueba.sql`](datos_prueba.sql) | Datos de ejemplo: 5 usuarios (uno por rol + demo de la app), 7 reportes, historial, asignaciones, evidencias y 4 avisos. |
| [`consultas.sql`](consultas.sql) | Las consultas de cada pantalla (app del ciudadano, panel del administrador y avisos). Las que modifican datos terminan en `ROLLBACK`. |
| [`pruebas/validar_bd.sh`](pruebas/validar_bd.sh) | Validación automática: compara el esquema con Flyway y prueba los datos y las consultas (ver sección 6; la validación manual está en la sección 7). |

## 1. Una sola fuente de verdad

La API crea y actualiza sus tablas **sola** al arrancar, con las migraciones Flyway de `backend/src/main/resources/db/migration` (V1, V2 y V3). **Esas migraciones son el esquema oficial.**

`cuidagua_db.sql` es el mismo esquema en un solo archivo, para revisarlo, entregarlo y levantar la base por separado. Se comprobó en PostgreSQL 16 que el esquema que crea este archivo es **idéntico** al que crean V1 + V2 + V3: mismas tablas, columnas, restricciones, índices y catálogos.

**Regla:** si se agrega una migración nueva (V4, V5…), hay que actualizar también `cuidagua_db.sql`. Nunca se edita una migración ya aplicada.

## 2. Diagrama entidad-relación

```mermaid
erDiagram
    ZONAS ||--o{ COLONIAS : "tiene"
    ZONAS ||--o{ REPORTES : "ubica"
    ZONAS ||--o{ AVISOS : "afecta"
    COLONIAS ||--o{ USUARIOS : "vive en"
    COLONIAS ||--o{ REPORTES : "ocurre en"
    COLONIAS ||--o{ AVISOS : "afecta"
    USUARIOS ||--o{ REPORTES : "registra"
    USUARIOS ||--o{ HISTORIAL_ESTADOS : "cambia estado"
    USUARIOS ||--o{ ASIGNACIONES : "atiende"
    USUARIOS ||--o{ AVISOS : "publica"
    REPORTES ||--o{ EVIDENCIAS : "tiene"
    REPORTES ||--o{ HISTORIAL_ESTADOS : "tiene"
    REPORTES ||--o{ ASIGNACIONES : "tiene"

    ZONAS {
        int id PK
        varchar nombre_zona
    }
    COLONIAS {
        int id PK
        varchar nombre UK
        int zona_id FK
    }
    USUARIOS {
        int id PK
        varchar nombre
        varchar correo UK
        varchar credencial_hash
        varchar rol
        timestamp fecha_registro
        varchar keycloak_id UK
        int colonia_id FK
    }
    REPORTES {
        int id PK
        varchar folio UK
        int usuario_id FK
        int zona_id FK
        int colonia_id FK
        varchar categoria
        text descripcion
        varchar ubicacion
        decimal latitud
        decimal longitud
        varchar estado
        varchar prioridad
        timestamp fecha_creacion
        timestamp fecha_actualizacion
    }
    EVIDENCIAS {
        int id PK
        int reporte_id FK
        varchar url_archivo
        timestamp fecha_carga
    }
    HISTORIAL_ESTADOS {
        int id PK
        int reporte_id FK
        varchar estado_anterior
        varchar estado_nuevo
        text observacion
        int responsable_id FK
        timestamp fecha
    }
    ASIGNACIONES {
        int id PK
        int reporte_id FK
        int responsable_id FK
        timestamp fecha_asignacion
    }
    AVISOS {
        int id PK
        int zona_id FK
        int colonia_id FK
        varchar titulo
        text mensaje
        varchar tipo
        varchar horario
        timestamp fecha_publicacion
        timestamp fecha_inicio
        timestamp fecha_restablecimiento
        int creado_por_id FK
        timestamp fecha_actualizacion
    }
```

## 3. Diccionario de datos

### `zonas` — zonas del servicio de agua
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| nombre_zona | VARCHAR(100) | NOT NULL | Zona Norte, Zona Centro, Zona Sur |

### `colonias` — colonias de cada zona
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| nombre | VARCHAR(100) | NOT NULL, UNIQUE | Centro, Las Flores, Del Valle, San Rafael, Jardines |
| zona_id | INT | NOT NULL, FK → zonas | Zona a la que pertenece |

### `usuarios`
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| nombre | VARCHAR(100) | NOT NULL | Nombre completo |
| correo | VARCHAR(150) | NOT NULL, UNIQUE | Correo de la cuenta |
| credencial_hash | VARCHAR(255) | NOT NULL | Siempre `KEYCLOAK`: la contraseña la guarda Keycloak, **no** esta base |
| rol | VARCHAR(20) | NOT NULL, CHECK | `ciudadano`, `personal` o `administrador` |
| fecha_registro | TIMESTAMP | DEFAULT ahora | Alta del usuario |
| keycloak_id | VARCHAR(64) | UNIQUE | Id del usuario en Keycloak (claim `sub` del token) |
| colonia_id | INT | FK → colonias | Colonia del ciudadano (opcional) |

### `reportes` — incidencias reportadas por la ciudadanía
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| folio | VARCHAR(20) | NOT NULL, UNIQUE | `CA-<año>-<consecutivo>`, ej. `CA-2026-000001` (secuencia `folio_reportes_seq`) |
| usuario_id | INT | NOT NULL, FK → usuarios | Quién lo reportó |
| zona_id | INT | FK → zonas | Zona (si se elige colonia, se toma de ella) |
| colonia_id | INT | FK → colonias | Colonia |
| categoria | VARCHAR(50) | NOT NULL, CHECK | `fuga`, `tuberia_danada`, `falta_suministro`, `baja_presion`, `agua_turbia`, `drenaje`, `otro` |
| descripcion | TEXT | NOT NULL | Qué pasa |
| ubicacion | VARCHAR(255) | | Dirección escrita |
| latitud / longitud | DECIMAL(10,8) / (11,8) | CHECK rango | Coordenadas GPS (opcionales) |
| estado | VARCHAR(30) | DEFAULT `pendiente`, CHECK | `pendiente`, `en_revision`, `en_proceso`, `resuelto`, `rechazado` |
| prioridad | VARCHAR(10) | NOT NULL, DEFAULT `media`, CHECK | `baja`, `media`, `alta` |
| fecha_creacion / fecha_actualizacion | TIMESTAMP | DEFAULT ahora | Fechas del reporte |

### `evidencias` — fotos o archivos de un reporte
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| reporte_id | INT | NOT NULL, FK → reportes | Reporte |
| url_archivo | VARCHAR(255) | NOT NULL | Dirección del archivo |
| fecha_carga | TIMESTAMP | DEFAULT ahora | Cuándo se subió |

### `historial_estados` — cada cambio de estado de un reporte
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| reporte_id | INT | NOT NULL, FK → reportes | Reporte |
| estado_anterior | VARCHAR(30) | CHECK | NULL en la primera fila (registro del reporte) |
| estado_nuevo | VARCHAR(30) | NOT NULL, CHECK | Estado al que pasó |
| observacion | TEXT | | Comentario (obligatorio en la API al rechazar) |
| responsable_id | INT | FK → usuarios | Quién hizo el cambio |
| fecha | TIMESTAMP | DEFAULT ahora | Cuándo |

### `asignaciones` — personal asignado a un reporte
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| reporte_id | INT | NOT NULL, FK → reportes | Reporte |
| responsable_id | INT | NOT NULL, FK → usuarios | Personal que lo atiende |
| fecha_asignacion | TIMESTAMP | DEFAULT ahora | Cuándo se asignó |

### `avisos` — avisos de suministro
| Columna | Tipo | Reglas | Descripción |
|---|---|---|---|
| id | SERIAL | PK | Identificador |
| zona_id | INT | FK → zonas (ON DELETE CASCADE) | Zona afectada; NULL = aviso general |
| colonia_id | INT | FK → colonias | Colonia afectada (opcional) |
| titulo | VARCHAR(150) | NOT NULL | Título |
| mensaje | TEXT | NOT NULL | Detalle |
| tipo | VARCHAR(30) | NOT NULL, CHECK | `corte`, `restablecimiento`, `mantenimiento`, `baja_presion` |
| horario | VARCHAR(100) | | Horario escrito, ej. `Jue · 08:00 – 14:00` |
| fecha_publicacion | TIMESTAMP | DEFAULT ahora | Publicación |
| fecha_inicio | TIMESTAMP | CHECK < restablecimiento | Inicio del corte (opcional) |
| fecha_restablecimiento | TIMESTAMP | | NULL = vigente hasta que se elimine |
| creado_por_id | INT | NOT NULL, FK → usuarios | Administrador que lo publicó |
| fecha_actualizacion | TIMESTAMP | | Última edición |

### Flujo de estados de un reporte
| Desde | Puede pasar a |
|---|---|
| `pendiente` | `en_revision`, `en_proceso`, `resuelto`, `rechazado` |
| `en_revision` | `en_proceso`, `resuelto`, `rechazado` |
| `en_proceso` | `resuelto`, `rechazado` |
| `resuelto`, `rechazado` | — (son finales) |

Lo valida la API; cada cambio queda en `historial_estados`.

## 4. Cómo usarla

Todo con el `docker-compose.yml` de `backend/` (PostgreSQL 16, base `cuidagua`, usuario `cuidagua`). Los comandos se corren **desde la carpeta `backend`**.

> ⚠️ **No cargues estos scripts sobre la base `cuidagua` de la API.** Esa base ya tiene sus tablas (las crea Flyway) y sus datos. Para probar los scripts se usa una base aparte, `cuidagua_demo`, que no afecta a la API.

**1. Prender PostgreSQL**
```
docker compose up -d db
```

**2. Crear la base de prueba y cargar el esquema y los datos**
```
docker compose exec db createdb -U cuidagua cuidagua_demo
docker compose exec db rm -rf /tmp/database
docker compose cp ../database db:/tmp/database
docker compose exec db psql -U cuidagua -d cuidagua_demo -f /tmp/database/cuidagua_db.sql
docker compose exec db psql -U cuidagua -d cuidagua_demo -f /tmp/database/datos_prueba.sql
```

**3. Probar las consultas**
```
docker compose exec db psql -U cuidagua -d cuidagua_demo -f /tmp/database/consultas.sql
```

**4. Entrar a la consola de PostgreSQL** (para escribir consultas a mano; se sale con `\q`)
```
docker compose exec db psql -U cuidagua -d cuidagua_demo
```
Comandos útiles dentro: `\dt` (tablas), `\d reportes` (columnas de una tabla).

**5. Borrar la base de prueba** (solo `cuidagua_demo`; la de la API no se toca)
```
docker compose exec db dropdb -U cuidagua cuidagua_demo
```

## 5. Respaldo y restauración

**Respaldar** la base de la API (no detiene nada ni borra datos):
```
docker compose exec db pg_dump -U cuidagua -d cuidagua -F c -f /tmp/respaldo_cuidagua.dump
docker compose cp db:/tmp/respaldo_cuidagua.dump ./respaldo_cuidagua.dump
```
Queda el archivo `backend/respaldo_cuidagua.dump`. **No se sube a GitHub** (tiene datos reales); guárdalo aparte.

**Restaurar** un respaldo en una base nueva, para revisarlo sin tocar la actual:
```
docker compose exec db createdb -U cuidagua cuidagua_restaurada
docker compose cp ./respaldo_cuidagua.dump db:/tmp/respaldo_cuidagua.dump
docker compose exec db pg_restore -U cuidagua -d cuidagua_restaurada /tmp/respaldo_cuidagua.dump
```

> No usar `docker compose down -v`: borra el volumen `pgdata` y con él todos los datos.

## 6. Validación automática

[`pruebas/validar_bd.sh`](pruebas/validar_bd.sh) comprueba todo de un jalón, en bases de prueba que crea y borra solo (`val_flyway`, `val_script`, `val_datos`):

1. **Esquema:** aplica Flyway V1 → V2 → V3 en una base y `cuidagua_db.sql` en otra, y compara tablas, columnas (tipo, tamaño, nulos y valor por defecto), restricciones, llaves foráneas, índices, secuencias, catálogos de zonas y colonias, y el `pg_dump --schema-only` completo.
2. **Datos:** carga `datos_prueba.sql` en una tercera base.
3. **Consultas:** corre `consultas.sql` y revisa que los conteos de todas las tablas no cambien (las consultas que modifican datos terminan en `ROLLBACK`).

Si algo es diferente, lo muestra y termina con error.

**En GitHub** corre solo en cada PR que cambie `database/` o las migraciones (workflow **Database CI**, `.github/workflows/database-ci.yml`).

**En tu computadora**, desde la carpeta `backend` (no toca la base de la API):
```
docker compose up -d db
docker compose exec db rm -rf /tmp/validacion
docker compose exec db mkdir -p /tmp/validacion
docker compose cp src/main/resources/db/migration db:/tmp/validacion/migration
docker compose cp ../database db:/tmp/validacion/database
docker compose exec -e PGUSER=cuidagua db bash /tmp/validacion/database/pruebas/validar_bd.sh /tmp/validacion/migration /tmp/validacion/database
```
Debe terminar con `RESULTADO: VALIDACIÓN EXITOSA`.

## 7. Validación manual de los scripts

Además de la validación automática, los scripts se probaron a mano en una instancia limpia de PostgreSQL 16 en Docker (puerto 5433), aparte de la base del backend para no afectarla.

**Comandos utilizados (Windows PowerShell):**
```
Get-Content database/cuidagua_db.sql   | docker exec -i pg-pruebas-bd psql -U admin -d cuidagua_test
Get-Content database/datos_prueba.sql  | docker exec -i pg-pruebas-bd psql -U admin -d cuidagua_test
Get-Content database/consultas.sql     | docker exec -i pg-pruebas-bd psql -U admin -d cuidagua_test
```

**Resultados:**
- Esquema: 8 tablas e índices creados correctamente.
- Datos: registros de usuarios, zonas y reportes insertados sin errores.
- Consultas: todos los JOIN y agrupaciones devolvieron resultados válidos.

## 8. Seguridad

- Las contraseñas **no** se guardan en esta base: las maneja Keycloak.
- La consulta pública de reportes (`GET /api/reportes` sin sesión) no expone nombre, descripción, dirección, coordenadas ni evidencias. Solo el panel (ADMIN o PERSONAL) ve el reporte completo.
- Las credenciales `cuidagua/cuidagua` son solo para desarrollo local.
