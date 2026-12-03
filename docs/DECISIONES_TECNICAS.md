# Decisiones técnicas del proyecto CuidAgua

**Última revisión documental:** 30 de noviembre de 2026.  
**Estado:** contiene tecnologías identificadas en el repositorio y decisiones que aún requieren validación del equipo.

## 1. Información general

- **Proyecto:** CuidAgua.
- **Tipo:** sistema móvil para reportar incidencias relacionadas con el servicio de agua.
- **Objetivo:** facilitar el reporte y seguimiento de incidencias y consultar información sobre el suministro hídrico.
- **Arquitectura general:** cliente-servidor.
- **Metodología documentada:** Scrum.
- **Repositorio:** GitHub, con ramas `main` y `develop`.

## 2. Arquitectura y tecnologías observadas

### 2.1 Aplicación móvil

- **Framework y lenguaje:** Flutter y Dart.
- **Estructura observada en el código:** directorios `models`, `screens` y `services` dentro de `lib/`.
- **Comunicación prevista:** consumo de la API REST del backend.
- **Programación asíncrona:** Dart `Future`, `async` y `await`.

La documentación anterior mencionaba Clean Architecture, pero la estructura actualmente observada en el repositorio no permite afirmar que esa arquitectura esté implementada. Si el equipo mantiene esa decisión, deberá documentarse y reflejarse en el código.

### 2.2 Backend

- **Lenguaje:** Java 21.
- **Framework:** Spring Boot 3.5.6, según la configuración y documentación del backend.
- **Comunicación:** API REST.
- **Persistencia:** PostgreSQL.
- **Migraciones:** Flyway.
- **Autenticación/autorización:** Keycloak 26, según el Compose del backend.

La aplicación backend contiene controladores y capas de servicio/repositorio. La validación integral de la comunicación entre móvil, API, autenticación y base de datos requiere pruebas de integración; esta documentación no acredita que dichas pruebas se hayan completado.

### 2.3 Panel administrativo

El panel administrativo aparece como una funcionalidad prevista en la documentación general. En la revisión documental realizada no se identificó una aplicación web administrativa independiente. Su alcance, tecnología y estado deben confirmarse antes de describirlo como funcionalidad implementada.

## 3. Tecnologías identificadas

| Componente | Tecnología / estado observado |
|---|---|
| Aplicación móvil | Flutter / Dart |
| Backend | Java 21 / Spring Boot 3.5.6 |
| API | REST |
| Base de datos | PostgreSQL; existen configuraciones 16 y 17 |
| Migraciones del backend | Flyway |
| Identidad | Keycloak 26 en Compose del backend |
| Contenedores | Docker |
| Orquestación local | Docker Compose |
| Control de versiones | Git / GitHub |

## 4. Decisiones funcionales documentadas

La documentación del proyecto contempla:

- Reporte ciudadano de incidencias relacionadas con el suministro de agua.
- Consulta de avisos y horarios de suministro por zona.
- Identificación y relación de zonas para organizar la información.
- Administración manual de horarios de suministro, según la decisión documentada previamente.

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

### 5.3 Diferencias que requieren resolución

Los dos entornos no deben considerarse equivalentes:

- Utilizan versiones distintas de PostgreSQL (17 y 16).
- Definen bases de datos y usuarios distintos.
- Mantienen volúmenes independientes.
- El Compose de la raíz inicializa mediante un archivo SQL; el backend utiliza Flyway.
- Ambos intentan publicar PostgreSQL en el puerto anfitrión `5432`, por lo que no deben ejecutarse simultáneamente con los valores predeterminados.

El equipo debe acordar cuál será el entorno estándar de desarrollo y cómo se administrarán las migraciones. Hasta entonces, no se debe cambiar unilateralmente ninguna configuración ni eliminar volúmenes.

Para instrucciones de ejecución y precauciones operativas, consultar `docs/GUIA_OPERATIVA_DEVOPS.md`.

## 6. Configuración y protección de secretos

- Las configuraciones locales se suministran mediante variables de entorno.
- Los archivos `.env` no deben versionarse ni compartirse.
- Los archivos `.env.example` sirven como plantillas y no deben contener credenciales reales.
- Las contraseñas y tokens deben mantenerse fuera de commits, issues y capturas públicas.

## 7. Organización del repositorio

Entre los directorios y archivos relevantes se encuentran:

- `backend/`: API Spring Boot, Dockerfile, Compose y migraciones.
- `database/`: SQL y recursos de base de datos.
- `docs/`: documentación técnica y operativa.
- `lib/` y archivos del proyecto Flutter: aplicación móvil.
- `docker-compose.yml`: entorno PostgreSQL de la raíz.
- `CONTRIBUTING.md`: reglas de colaboración y Git Flow.
- `.env.example`: plantilla de variables para el entorno de la raíz.

La estructura debe actualizarse cuando se incorporen o reorganicen componentes.

## 8. Flujo de trabajo Git

El repositorio documenta un flujo basado en Git Flow:

- `main`: versiones estables.
- `develop`: integración del desarrollo.
- `feature/*`, `fix/*` y `docs/*`: cambios de funcionalidad, correcciones y documentación.
- `release/*` y `hotfix/*`: preparación de versiones y correcciones urgentes.

Las contribuciones se proponen mediante Pull Requests conforme a `CONTRIBUTING.md`. Al 30 de noviembre de 2026, GitHub tiene activos los rulesets `Proteccion-main` y `Proteccion-develop`: ambos exigen Pull Request y al menos una aprobación, y bloquean la eliminación y los force pushes en sus respectivas ramas.

## 9. Decisiones y validaciones pendientes

Se requiere acuerdo y/o evidencia del equipo para:

1. Definir el Compose y la versión de PostgreSQL que serán el estándar de desarrollo.
2. Acordar una estrategia única de inicialización y migración de esquema.
3. Confirmar la conexión efectiva de la API con la base de datos del entorno elegido.
4. Ejecutar y registrar pruebas de salud, persistencia y reinicio de servicios.
5. Validar la integración móvil–API, incluyendo autenticación y formato de respuestas.
6. Confirmar el alcance y estado del panel administrativo.
7. Confirmar la arquitectura móvil que realmente se adoptará.
8. Definir la estrategia de despliegue, cuando el alcance del proyecto la requiera.

**Criterio de documentación:** una tecnología presente en archivos de configuración se registra como configuración observada; una funcionalidad solo se considera verificada cuando existen pruebas o evidencia de ejecución. Los acuerdos pendientes no se presentan como decisiones aprobadas.

---

**CuidAgua — Tecnología al servicio de una mejor gestión del agua.**