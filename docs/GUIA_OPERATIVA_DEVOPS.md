# Guía operativa de DevOps — CuidAgua

**Estado:** documentación de los entornos existentes; pendiente de validación práctica por el equipo.  
**Rama base de referencia:** `develop`.

## 1. Objetivo

Esta guía describe cómo identificar y ejecutar los dos entornos Docker Compose que actualmente existen en el repositorio. No declara que ambos sean equivalentes ni decide cuál será el entorno definitivo.

## 2. Requisitos

- Git.
- Docker Desktop con Docker Compose habilitado.
- Acceso al repositorio CuidAgua.
- Un archivo de variables de entorno local cuando el entorno lo requiera.

No compartas archivos `.env`, contraseñas, tokens ni salidas que contengan secretos. Los archivos `.env` deben permanecer fuera del control de versiones; el repositorio incluye reglas para ignorarlos y plantillas `.env.example`.

## 3. Entorno de base de datos en la raíz

**Ubicación:** raíz del repositorio, archivo `docker-compose.yml`.

Este Compose levanta únicamente PostgreSQL:

| Elemento | Configuración del repositorio |
|---|---|
| Imagen | `postgres:17` |
| Servicio | `postgres` |
| Contenedor | `cuidagua_postgres` |
| Base de datos | `POSTGRES_DB` (plantilla: `cuidagua_db`) |
| Usuario | `POSTGRES_USER` (plantilla: `cuidagua_user`) |
| Puerto anfitrión | `POSTGRES_PORT` (plantilla: `5432`) |
| Volumen | `postgres_data` |
| Inicialización | `database/cuidagua_db.sql` montado en `/docker-entrypoint-initdb.d` |

### Preparación y ejecución

Desde la carpeta raíz del repositorio:

1. Copia `.env.example` como `.env`.
2. Configura localmente una contraseña segura en `.env`; no la publiques ni la compartas.
3. Ejecuta `docker compose up -d`.
4. Comprueba el estado con `docker compose ps`.
5. Revisa los registros del servicio si el contenedor no alcanza el estado saludable.

El script de `/docker-entrypoint-initdb.d` se ejecuta al inicializar un directorio de datos vacío. Modificar el SQL después de que el volumen ya fue inicializado no vuelve a ejecutar automáticamente ese script.

Para detener este entorno sin borrar los datos, ejecuta `docker compose down`. **No uses `docker compose down -v`** salvo que exista una decisión explícita de eliminar el volumen y se haya respaldado lo necesario.

## 4. Entorno completo del backend

**Ubicación:** carpeta `backend/`, archivo `docker-compose.yml`.

Este Compose levanta PostgreSQL, Keycloak y la API:

| Servicio | Configuración del repositorio |
|---|---|
| `db` | PostgreSQL 16; base y usuario `cuidagua`; volumen `pgdata` |
| `keycloak` | Keycloak 26; puerto anfitrión 8180 |
| `api` | Construida desde `backend/Dockerfile`; puerto anfitrión 8080 |

La base del backend utiliza Flyway para aplicar las migraciones ubicadas en `backend/src/main/resources/db/migration/`. La configuración del backend indica que su esquema y proceso de migración son distintos del SQL de inicialización de la raíz.

### Preparación y ejecución

Desde la carpeta `backend/`:

1. Revisa `backend/.env.example`.
2. Si se requiere conectar desde un teléfono físico, crea `backend/.env` y configura `IP_LAN` con la dirección LAN de la computadora. No publiques ese archivo.
3. Ejecuta `docker compose up --build`.
4. Comprueba los servicios con `docker compose ps`.
5. Cuando la API esté lista, la documentación del backend indica que el endpoint de salud es `http://localhost:8080/actuator/health`.

Para detener los servicios sin eliminar los datos, utiliza `docker compose down` desde `backend/`. Evita `docker compose down -v`: elimina el volumen de la base de datos de ese entorno.

Las credenciales de desarrollo descritas en la documentación del backend son exclusivamente para pruebas locales; no deben reutilizarse en producción ni exponerse públicamente.

## 5. Advertencia: no ejecutar ambos Compose a la vez

Los dos archivos Compose publican PostgreSQL en el puerto anfitrión `5432`. El Compose del backend también publica los puertos `8080` y `8180`. Por ello:

- No levantes simultáneamente el Compose de la raíz y el Compose de `backend/` en la misma computadora con sus puertos predeterminados.
- Los volúmenes `postgres_data` y `pgdata` son independientes; no contienen automáticamente los mismos datos.
- La base raíz (`cuidagua_db` en la plantilla) y la base del backend (`cuidagua`) no son intercambiables por el solo hecho de usar PostgreSQL.
- No cambies versiones, nombres de bases, scripts ni migraciones hasta que las personas responsables de base de datos y backend acuerden la estrategia.

## 6. Qué significa sincronizar cambios

Git sincroniza archivos versionados —por ejemplo, Compose, Dockerfile, scripts y migraciones—, pero **no sincroniza automáticamente los datos** guardados en los volúmenes Docker de cada integrante.

Cuando se incorporen cambios al esquema, el equipo debe seguir el mecanismo de migración acordado. En el backend, las migraciones Flyway están versionadas; el SQL de inicialización de la raíz se aplica únicamente al crear un volumen nuevo.

## 7. Lista de verificación operativa

Registrar fecha, responsable, entorno y resultado al realizar cada comprobación:

- [ ] Docker Desktop está iniciado.
- [ ] Se identificó qué archivo Compose corresponde al entorno que se desea ejecutar.
- [ ] No hay otro entorno ocupando los mismos puertos.
- [ ] Los servicios aparecen en ejecución.
- [ ] PostgreSQL alcanza el estado saludable.
- [ ] La API responde al endpoint de salud (solo para el entorno backend).
- [ ] Se comprobó la conexión de la API con PostgreSQL.
- [ ] Se realizó una prueba controlada de persistencia y se verificó después de reiniciar el servicio.
- [ ] Se confirmó que no se expusieron secretos.
- [ ] Se registraron los resultados y cualquier incidencia.

Una casilla solo debe marcarse cuando exista evidencia de la ejecución. Esta guía por sí sola no demuestra que las pruebas se hayan realizado.

## 8. Decisiones pendientes del equipo

Antes de declarar un único entorno estándar, confirmar y documentar:

1. Si el entorno oficial para desarrollo local será el Compose de la raíz, el Compose del backend o una configuración consolidada.
2. La versión de PostgreSQL que se utilizará.
3. La base de datos y el esquema oficiales.
4. Si el SQL de la raíz se conservará como mecanismo de inicialización, se migrará a Flyway o se retirará.
5. Cómo se respaldarán y migrarán datos locales cuando cambie el esquema.
6. Quién valida los cambios de base de datos y backend.

**Importante:** estas decisiones requieren acuerdo de los responsables técnicos del equipo. Esta guía documenta el estado observado y evita asumir decisiones que todavía no están confirmadas.
