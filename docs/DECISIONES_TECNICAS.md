# Decisiones técnicas del proyecto CuidAgua

## 1. Información general

- **Proyecto:** CuidAgua.
- **Tipo:** Aplicación móvil para reportar incidencias relacionadas con el servicio de agua.
- **Objetivo:** Facilitar el reporte y seguimiento de incidencias relacionadas con el suministro hídrico.
- **Arquitectura general:** Cliente-servidor.
- **Metodología de desarrollo:** Scrum.
- **Equipo:** Cinco integrantes.

## 2. Arquitectura del sistema

El proyecto utiliza una arquitectura cliente-servidor para permitir la comunicación entre la aplicación móvil, el backend y la base de datos.

### 2.1 Aplicación móvil
- **Framework:** Flutter.
- **Lenguaje:** Dart.
- **Arquitectura:** Clean Architecture.
- **Capas:** Dominio, Datos y Presentación.
- **Comunicación:** API REST.

### 2.2 Backend
- **Lenguaje:** Java 21.
- **Framework:** Spring Boot 3.5.
- **Comunicación:** API REST.
- **Persistencia:** Spring Data JPA e Hibernate.

### 2.3 Autenticación
- **Proveedor:** Keycloak 26.
- **Protocolo:** OAuth 2.0 / OpenID Connect.
- **Validación de acceso a la API:** JWT.

## 3. Tecnologías seleccionadas

| Componente | Tecnología |
|---|---|
| Aplicación móvil | Flutter / Dart |
| Backend | Java 21 / Spring Boot 3.5 |
| Base de datos integrada | PostgreSQL 16 |
| Migraciones de esquema | Flyway |
| Autenticación | Keycloak 26 |
| Contenedores | Docker |
| Orquestación | Docker Compose |
| Control de versiones | Git y GitHub |
| Panel administrativo | Aplicación web |

## 4. Decisiones funcionales

- La identificación de zonas utilizará un enfoque combinado.
- Los horarios de suministro de agua serán administrados manualmente.
- La aplicación móvil se comunicará con el backend mediante una API REST.
- PostgreSQL almacenará la información relacionada con usuarios, reportes, zonas y avisos.
- El panel administrativo permitirá gestionar la información de las incidencias.

## 5. Decisión provisional sobre el entorno integrado

<text></text>
**Estado:** decisión técnica provisional para desbloquear la integración y estandarizar las instrucciones de desarrollo. Se adopta por recomendación de la responsable de Scrum Master/DevOps; no se registra como aprobación colectiva del equipo. Deberá revisarse cuando el equipo pueda validarla.

### 5.1 Configuración recomendada

Para ejecutar conjuntamente API, base de datos y autenticación, el punto de entrada recomendado es **`backend/docker-compose.yml`**, ejecutado desde la carpeta `backend/`.

| Parámetro | Valor |
|---|---|
| PostgreSQL | `postgres:16` |
| Base de datos | `cuidagua` |
| Usuario | `cuidagua` |
| Puerto PostgreSQL | `5432` |
| Volumen Docker | `pgdata` |
| API | `http://localhost:8080` |
| Keycloak | `http://localhost:8180` |
| Migraciones | Flyway al iniciar la API |

Las credenciales predeterminadas del Compose son únicamente para desarrollo local. No deben reutilizarse en producción. Si se configura `POSTGRES_PASSWORD` en `backend/.env`, debe mantenerse consistente con la configuración de la API.

### 5.2 Comandos del entorno integrado

Desde la raíz del repositorio:

```bash
cd backend
docker compose up --build -d
docker compose ps
```

Para consultar los registros:

```bash
docker compose logs -f api
```

Para detener los servicios sin eliminar el volumen:

```bash
docker compose down
```

**Protección de datos:** no ejecutar `docker compose down -v` como procedimiento rutinario. La opción `-v` elimina los volúmenes administrados por Compose y puede borrar los datos locales de PostgreSQL.

### 5.3 Migraciones y esquema de base de datos

- Flyway es el mecanismo de referencia para crear y evolucionar el esquema utilizado por la API.
- Las migraciones se encuentran en `backend/src/main/resources/db/migration/` y deben versionarse junto con los cambios de entidades y repositorios.
- Hibernate utiliza validación del esquema; no debe utilizarse para crear automáticamente tablas.
- Cada cambio estructural debe incluir su migración incremental y pruebas pertinentes.
- No se deben editar migraciones ya aplicadas en entornos compartidos; se agrega una nueva versión.
- El script `database/cuidagua_db.sql` y el Compose de la raíz corresponden a una configuración independiente anterior. Se conservan por ahora, pero **no deben combinarse con el entorno integrado del backend** ni utilizarse como una segunda fuente de esquema para la API.

### 5.4 Configuración alternativa de Codespaces

`backend/docker-compose.dev.yml` se conserva como alternativa para GitHub Codespaces / Dev Containers. Utiliza PostgreSQL 16, la base `cuidagua` y Flyway, pero está orientado al flujo de desarrollo dentro del contenedor. No debe levantarse simultáneamente con `backend/docker-compose.yml` en el mismo entorno cuando compartan recursos o puertos.

### 5.5 Conflicto con el Compose de la raíz

El archivo `docker-compose.yml` de la raíz utiliza PostgreSQL 17, la base `cuidagua_db`, el usuario `cuidagua_user` y el volumen `postgres_data`; además, carga `database/cuidagua_db.sql` al inicializar una base vacía. El Compose del backend utiliza PostgreSQL 16, la base `cuidagua`, el usuario `cuidagua` y Flyway.

Ambas configuraciones publican el puerto `5432` por defecto, por lo que no deben iniciarse simultáneamente con su configuración actual. Los volúmenes locales tampoco se sincronizan mediante Git: cada integrante mantiene sus propios datos en su equipo.

**No se elimina ni modifica todavía** el Compose de la raíz ni el SQL asociado. Su retiro o migración requiere revisar primero si algún integrante o entorno depende de ellos y definir cómo conservar los datos existentes.

## 6. Seguridad y configuración

- Las credenciales se configuran mediante variables de entorno.
- Los archivos `.env` no deben subirse al repositorio.
- Los archivos `.env.example` documentan las variables necesarias sin incluir secretos reales.
- Las contraseñas predeterminadas de desarrollo no son aptas para producción.
- No se deben publicar secretos de Keycloak ni credenciales administrativas.

## 7. Organización del repositorio

- `backend/`: API, configuración de Docker y migraciones Flyway.
- `database/`: script SQL heredado que se conserva durante la transición.
- `docs/`: documentación técnica y acuerdos del proyecto.
- `scripts/`: comandos y herramientas auxiliares.
- `docker-compose.yml`: Compose independiente heredado en la raíz.
- `README.md`: descripción general e instrucciones del repositorio.

## 8. Flujo de trabajo Git

El proyecto utiliza Git Flow para organizar el desarrollo colaborativo.

- `main`: versiones estables.
- `develop`: integración de funcionalidades.
- `feature/*`, `fix/*`, `docs/*`, `release/*` y `hotfix/*`: ramas de trabajo según su propósito.

Los cambios se integrarán mediante Pull Requests, siguiendo las reglas establecidas en `CONTRIBUTING.md`.

## 9. Validaciones pendientes

La decisión provisional de entorno no equivale a una validación técnica ejecutada. Antes de darla por cerrada se debe comprobar:

1. Arranque de PostgreSQL, Keycloak y API con `backend/docker-compose.yml`.
2. Aplicación correcta de todas las migraciones Flyway en una base de datos nueva.
3. Conexión de la API con PostgreSQL y estado saludable del endpoint `/actuator/health`.
4. Persistencia de datos después de detener y volver a iniciar los contenedores sin borrar el volumen.
5. Compatibilidad de la migración pendiente asociada a los cambios de entidades de la API.
6. Instrucciones consistentes en los README de la raíz y del backend.

---

**CuidAgua — Tecnología al servicio de una mejor gestión del agua.**
