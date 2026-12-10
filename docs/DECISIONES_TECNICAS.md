# Decisiones técnicas del proyecto CuidAgua

**Última revisión documental:** 9 de diciembre de 2026.  
**Base de revisión:** rama develop después de integrar los PR #17, #21, #20 y #16.  
**Estado:** configuración observada; las validaciones prácticas pendientes se identifican expresamente.

## 1. Información general

- **Proyecto:** CuidAgua.
- **Tipo:** sistema móvil para reportar incidencias relacionadas con el servicio de agua.
- **Objetivo:** facilitar el reporte y seguimiento de incidencias y consultar información sobre el suministro hídrico.
- **Arquitectura general:** cliente-servidor.
- **Metodología documentada:** Scrum.
- **Repositorio:** GitHub, con ramas `main` y `develop`.

## 2. Arquitectura y tecnologías observadas

### 2.1 Aplicaciones Flutter

- **Framework y lenguaje:** Flutter y Dart.
- **Puntos de entrada:** `lib/main.dart` para la aplicación ciudadana y `lib/main_admin.dart` para el panel administrativo.
- **Organización observada:** pantallas separadas, modelos, servicios y widgets.
- **Comunicación:** consumo de la API REST mediante `ApiService`.

La estructura observada no permite afirmar que Clean Architecture esté implementada de forma completa; por ello, se documenta la organización real del código y no una arquitectura idealizada.

### 2.2 Backend

- **Lenguaje:** Java 21.
- **Framework:** Spring Boot 3.5.6, según la configuración y documentación del backend.
- **Comunicación:** API REST.
- **Persistencia:** PostgreSQL.
- **Migraciones:** Flyway.
- **Autenticación/autorización:** Keycloak 26, según el Compose del backend.

La aplicación backend contiene controladores y capas de servicio/repositorio. La validación integral de la comunicación entre móvil, API, autenticación y base de datos requiere pruebas de integración; esta documentación no acredita que dichas pruebas se hayan completado.

### 2.3 Panel administrativo

El panel administrativo está implementado como una interfaz Flutter separada, con punto de entrada `lib/main_admin.dart`. No es un backend ni un frontend desarrollado con otra tecnología. Su ejecución web y sus operaciones dependen de la API y de los permisos de los roles administrativos.

## 3. Tecnologías identificadas

| Componente | Tecnología / estado observado |
|---|---|
| Aplicación móvil | Flutter / Dart |
| Backend | Java 21 / Spring Boot 3.5.6 |
| API | REST |
| Base de datos integrada | PostgreSQL 16; Compose heredado de raíz usa PostgreSQL 17 |
| Migraciones del backend | Flyway |
| Identidad | Keycloak 26 en Compose del backend |
| Contenedores | Docker |
| Orquestación local | Docker Compose |
| Control de versiones | Git / GitHub |

## 4. Decisiones funcionales documentadas

El repositorio integrado contempla inicio de sesión y registro de ciudadanos, consulta y envío de reportes, consulta de reportes propios, operaciones administrativas protegidas por rol, consulta y administración de avisos y consulta de zonas y colonias. La integración de código y las pruebas automatizadas no equivalen por sí solas a una validación manual completa en todos los dispositivos y escenarios.

Las decisiones funcionales que continúan pendientes de acuerdo deben mantenerse registradas en las incidencias de GitHub correspondientes y no asumirse como definitivas.

## 5. Infraestructura y entornos Docker

Actualmente existen dos archivos Compose con propósitos y configuraciones diferentes:

### 5.1 Compose de la raíz

- Archivo: `docker-compose.yml`.
- PostgreSQL 17.
- Plantilla de base de datos: `cuidagua_db`.
- Plantilla de usuario: `cuidagua_user`.
- Puerto anfitrión predeterminado: `5432`.
- Volumen: `postgres_data`.
- Inicialización mediante `database/cuidagua_db.sql` al crear un directorio de datos vacío.

### 5.2 Compose del backend

- Archivo: `backend/docker-compose.yml`.
- PostgreSQL 16.
- Base y usuario configurados como `cuidagua`.
- Keycloak 26.
- API construida desde `backend/Dockerfile`, con puerto anfitrión `8080`.
- Keycloak publica el puerto anfitrión `8180`.
- Volumen de PostgreSQL: `pgdata`.
- Migraciones administradas por Flyway desde `backend/src/main/resources/db/migration/`.

### 5.3 Diferencias entre entornos

Los dos entornos no deben considerarse equivalentes:

- Utilizan versiones distintas de PostgreSQL (17 y 16).
- Definen bases de datos y usuarios distintos.
- Mantienen volúmenes independientes.
- El Compose de la raíz inicializa mediante un archivo SQL; el backend utiliza Flyway.
- Ambos intentan publicar PostgreSQL en el puerto anfitrión `5432`, por lo que no deben ejecutarse simultáneamente con los valores predeterminados.

El punto de entrada recomendado para ejecutar conjuntamente API, PostgreSQL y Keycloak es `backend/docker-compose.yml`. Esta es una recomendación operativa basada en la configuración presente en el repositorio; no constituye aprobación colectiva ni acredita una validación manual completa. No se elimina ni modifica el Compose raíz ni su SQL asociado.

El Compose raíz utiliza PostgreSQL 17, `cuidagua_db`, `cuidagua_user`, el volumen `postgres_data` y `database/cuidagua_db.sql`. Los Compose del backend utilizan PostgreSQL 16, la base `cuidagua`, el volumen propio del entorno y Flyway. Ambos publican el puerto 5432 y no deben levantarse simultáneamente con sus valores predeterminados.

El Compose `backend/docker-compose.dev.yml` es la alternativa para Codespaces / Dev Containers. No debe ejecutarse a la vez que el Compose integrado u otros entornos que compartan puertos o recursos.

Para instrucciones de ejecución y precauciones operativas, consultar `backend/README.md`.

## 6. Base de datos y migraciones

Flyway es la fuente de verdad del esquema utilizado por la API. En develop están integradas las siguientes migraciones:

| Migración | Alcance |
|---|---|
| V1__esquema_base_de_datos.sql | Esquema inicial de usuarios, zonas, reportes, evidencias, historial, asignaciones y avisos |
| V2__ajustes_api.sql | Vinculación con Keycloak, ajustes de avisos, restricciones, folios e índices |
| V3__datos_pantallas_app.sql | Catálogo de colonias, relación con usuarios/reportes/avisos, ubicación y prioridad de reportes, estados y categorías adicionales, horario de avisos |

La V3 del PR #17 ya está integrada en develop y no debe describirse como pendiente. Los cambios futuros deben agregarse mediante una nueva migración incremental; no se deben editar migraciones aplicadas en bases compartidas. Hibernate valida el esquema y no lo crea automáticamente. El SQL heredado de database/cuidagua_db.sql no debe importarse en una base administrada por Flyway.

## 7. Configuración y protección de secretos

- Las configuraciones locales se suministran mediante variables de entorno.
- Los archivos `.env` no deben versionarse ni compartirse.
- Los archivos `.env.example` sirven como plantillas y no deben contener credenciales reales.
- Las contraseñas y tokens deben mantenerse fuera de commits, issues y capturas públicas.

## 8. Organización del repositorio

Entre los directorios y archivos relevantes se encuentran:

- `backend/`: API Spring Boot, Dockerfile, Compose y migraciones.
- `database/`: SQL y recursos de base de datos.
- `docs/`: documentación técnica y operativa.
- `lib/` y archivos del proyecto Flutter: aplicación móvil.
- `docker-compose.yml`: entorno PostgreSQL de la raíz.
- `CONTRIBUTING.md`: reglas de colaboración y Git Flow.
- `.env.example`: plantilla de variables para el entorno de la raíz.

La estructura debe actualizarse cuando se incorporen o reorganicen componentes.

## 9. Flujo de trabajo Git

El repositorio documenta un flujo basado en Git Flow:

- `main`: versiones estables.
- `develop`: integración del desarrollo.
- `feature/*`, `fix/*` y `docs/*`: cambios de funcionalidad, correcciones y documentación.
- `release/*` y `hotfix/*`: preparación de versiones y correcciones urgentes.

Las contribuciones se proponen mediante Pull Requests conforme a `CONTRIBUTING.md`. Las reglas de protección deben consultarse directamente en GitHub, ya que pueden cambiar.

## 10. Evidencia de validaciones automatizadas

En el commit `1caec5bab595ccfc04dcaadd32392bdec88293d0` del PR #18, GitHub Actions registró la ejecución [Backend CI #48271027585](https://github.com/Sofi06ms/CuidAgua/actions/runs/48271027585) con resultado **success** (9 de diciembre de 2026). Los trabajos completados fueron:

- **Flutter analyze and widget tests:** instalación de dependencias, análisis de Dart y pruebas Flutter.
- **Maven tests and PostgreSQL integration (Java 21):** pruebas Maven y de integración con PostgreSQL.
- **Docker Compose PostgreSQL, Keycloak and API:** validación de la configuración, construcción y arranque de los tres servicios; respuesta HTTP de Actuator; descubrimiento del realm de Keycloak; aplicación de Flyway V1, V2 y V3; y persistencia de un registro de prueba después de reiniciar el contenedor PostgreSQL.

La ejecución acredita la validación automatizada del entorno integrado en un runner limpio de GitHub Actions. No sustituye las pruebas manuales de los flujos funcionales completos desde Flutter ni una verificación en los equipos locales. GitHub Actions debe volver a ejecutarse y aprobarse sobre el commit final del PR antes de integrarlo.

## 11. Validaciones manuales pendientes

Se requiere evidencia del equipo para:

1. La construcción y el arranque integrado, los health checks de API y Keycloak, las migraciones V1–V3 y la persistencia tras reiniciar PostgreSQL ya cuentan con evidencia automatizada en GitHub Actions; el equipo puede repetirlos en su entorno local si necesita validar su configuración particular.
2. Registrar pruebas funcionales de login, registro, reportes, avisos y permisos desde Flutter contra el backend real.
3. Revisar las instrucciones de Codespaces y ejecución local.

**Criterio de documentación:** una tecnología presente en archivos de configuración se registra como configuración observada; una prueba automatizada se identifica como tal; una validación manual solo se considera realizada cuando existe evidencia de su ejecución. Las recomendaciones provisionales no se presentan como acuerdos colectivos.

---

**CuidAgua — Tecnología al servicio de una mejor gestión del agua.**