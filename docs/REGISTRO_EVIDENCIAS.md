# Registro de evidencias de gestión — CuidAgua

**Corte documental:** 30 de noviembre de 2026.  
**Propósito:** concentrar enlaces a evidencias verificables de gestión Scrum y DevOps. Este registro distingue los cambios efectivamente publicados en GitHub de las actividades que todavía requieren revisión, acuerdos o pruebas.

## 1. Evidencias verificables en GitHub

| Evidencia | Qué permite comprobar | Estado al corte |
|---|---|---|
| [PR #9 — Guía operativa de gestión Scrum](https://github.com/Sofi06ms/CuidAgua/pull/9) | Propuesta de guía Scrum, plantilla de Pull Request y plantillas para tareas y reportes de errores | Abierta; pendiente de revisión e integración |
| [Issue #11 — Acuerdos de dinámica Scrum](https://github.com/Sofi06ms/CuidAgua/issues/11) | Registro de los acuerdos organizativos pendientes: Product Owner, Sprints, eventos, backlog y Definición de Terminado | Abierta; requiere acuerdos reales del equipo |
| [Issue #10 — Decisiones funcionales](https://github.com/Sofi06ms/CuidAgua/issues/10) | Seguimiento de decisiones funcionales pendientes de la integración | Abierta; requiere decisiones del equipo |
| [PR #12 — Guía operativa DevOps](https://github.com/Sofi06ms/CuidAgua/pull/12) | Propuesta de guía de entornos Docker y actualización de decisiones técnicas | Abierta; pendiente de revisión e integración |
| [Issue #13 — Entorno Docker y migraciones](https://github.com/Sofi06ms/CuidAgua/issues/13) | Registro de discrepancias entre Compose raíz y Compose del backend y acuerdos técnicos necesarios | Abierta; requiere acuerdo de responsables técnicos |
| [PR #14 — Backend CI con GitHub Actions](https://github.com/Sofi06ms/CuidAgua/pull/14) | Workflow para ejecutar pruebas Maven del backend con Java 21 en PR y pushes a `develop` y `main` | Abierta; workflow actualizado a actions v5 y segunda ejecución exitosa; pendiente de revisión e integración |
| [Ejecución CI inicial de PR #14](https://github.com/Sofi06ms/CuidAgua/actions/runs/46468410353) | Primera ejecución automática de compilación y pruebas del backend | Exitosa: 39 pruebas, 0 fallos, 0 errores y 0 omitidas |
| [Segunda ejecución CI de PR #14](https://github.com/Sofi06ms/CuidAgua/actions/runs/46468866917) | Verificación del workflow después de actualizar checkout y setup-java a v5 | Exitosa: 39 pruebas, 0 fallos, 0 errores y 0 omitidas; `BUILD SUCCESS` |
| [Ruleset `Proteccion-main`](https://github.com/Sofi06ms/CuidAgua/settings/rules/26727348) | Protección de la rama estable: Pull Request, una aprobación, bloqueo de eliminación y force push | Activo y verificado el 30 de noviembre de 2026 |
| [Ruleset `Proteccion-develop`](https://github.com/Sofi06ms/CuidAgua/settings/rules/28410767) | Protección de la rama de integración: Pull Request, una aprobación, bloqueo de eliminación y force push | Activo y verificado el 30 de noviembre de 2026 |

## 2. Actividades documentales y de automatización realizadas

A partir de los cambios visibles en las Pull Requests anteriores, se puede acreditar que se prepararon:

- Una guía operativa Scrum con responsabilidades, artefactos, eventos, impedimentos y propuesta de Definición de Terminado.
- Una plantilla de Pull Request para describir alcance, criterios de aceptación, pruebas y riesgos.
- Una plantilla de Issue para tareas y otra para reportes de errores.
- Una guía operativa para los dos entornos Docker Compose presentes en el repositorio.
- Una actualización del documento de decisiones técnicas para distinguir configuración observada de funcionalidad probada.
- Incidencias para hacer visibles decisiones funcionales, acuerdos Scrum y decisiones de infraestructura pendientes.
- Un workflow de integración continua para el backend, con Java 21 y Maven. Tras actualizar las acciones de checkout y setup-java de v4 a v5, la segunda ejecución terminó correctamente: 39 pruebas, 0 fallos, 0 errores, 0 omitidas y `BUILD SUCCESS`.

Estas evidencias acreditan preparación y publicación de propuestas en ramas/PR; no acreditan su aprobación, integración ni adopción por el equipo.

## 3. Evidencias técnicas que todavía deben recopilarse

Completar cada registro únicamente después de ejecutar la comprobación correspondiente:

| Comprobación | Evidencia que debe conservarse | Estado |
|---|---|---|
| Arranque del entorno Docker elegido | Salida de `docker compose ps` y estado saludable de servicios | PostgreSQL local verificado saludable; falta validar el entorno oficial acordado por el equipo |
| Conexión PostgreSQL | Salida de conexión que no exponga contraseñas ni tokens | Conexión local a `cuidagua_db` verificada; no se encontraron relaciones en el esquema consultado |
| Conexión API–base de datos | Respuesta de salud y logs relevantes sin secretos | Pendiente de validar |
| Persistencia después de reinicio | Resultado de prueba controlada antes y después del reinicio | Pendiente de validar con datos de prueba y entorno acordado |
| Ejecución de migraciones | Logs de Flyway o evidencia del mecanismo que acuerde el equipo | Pendiente de validar |
| Protección de secretos | Revisión de archivos versionados y confirmación de que secretos no fueron publicados | `.env` local verificado como ignorado; rotación de credencial local expuesta pendiente |
| Pruebas automatizadas backend | Resultado del workflow de GitHub Actions | Dos ejecuciones exitosas en PR #14; la segunda, tras actualizar acciones a v5, reportó 39 pruebas, 0 fallos, 0 errores y 0 omitidas |
| Pruebas de integración backend | Resultado de `mvn verify` con PostgreSQL disponible | Pendiente; el workflow inicial ejecuta `mvn test`, no las pruebas de integración `*IT` |
| Integración móvil–API | Pruebas de los flujos acordados, con resultados y versiones | Pendiente de validar |

No adjuntar archivos `.env`, contraseñas, tokens, datos personales ni capturas que los muestren. Antes de compartir logs, revisar y ocultar cualquier valor sensible.

## 4. Evidencias Scrum que dependen de eventos reales

| Evento o acuerdo | Registro que debe generarse | Estado |
|---|---|---|
| Designación del Product Owner | Acuerdo con fecha y participantes | Pendiente |
| Sprint Planning | Objetivo, fechas, participantes y elementos seleccionados | Pendiente |
| Daily Scrum | Seguimiento del progreso y adaptación del plan, según la dinámica acordada | Pendiente |
| Sprint Review | Incremento demostrado, comentarios y decisiones | Pendiente |
| Sprint Retrospective | Aprendizajes y acciones de mejora acordadas | Pendiente |
| Aprobación de Definición de Terminado | Versión revisada y aceptación explícita del equipo | Pendiente |
| Seguimiento de impedimentos | Bloqueo verificable, acción, responsable voluntario y fecha de seguimiento | Pendiente |

No crear actas retrospectivas ni atribuir compromisos a integrantes sin confirmación. Las plantillas son formatos vacíos hasta que los eventos sucedan.

## 5. Cómo mantener este registro

Para cada evidencia nueva, anotar:

- Fecha real de la actividad.
- Rol y persona que realizó o aceptó la actividad.
- Descripción concreta de lo realizado.
- Enlace al commit, Pull Request, Issue, prueba o acta correspondiente.
- Resultado observado.
- Pendientes y limitaciones.

**Criterio de integridad:** una Pull Request abierta demuestra que existe una propuesta de cambio, no que ya fue aprobada. Una configuración presente en el repositorio demuestra que está definida en archivos, no que el servicio se ejecutó correctamente. Una plantilla demuestra que existe un formato, no que se celebró un evento Scrum. Un workflow exitoso acredita únicamente las pruebas que ejecutó; no sustituye las pruebas de integración ni la validación funcional completa.
