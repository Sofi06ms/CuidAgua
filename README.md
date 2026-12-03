# CuidAgua



Sistema inteligente de reportes de incidencias de agua.



CuidAgua es una aplicación tecnológica de impacto social enfocada en la población de México. Su objetivo es facilitar a los ciudadanos el reporte de fugas de agua, daños en tuberías y otras incidencias relacionadas con el suministro hídrico.



Además, busca mejorar la comunicación entre los ciudadanos y las autoridades mediante notificaciones sobre los horarios y la disponibilidad del suministro de agua en sus zonas.



## Características principales



- **Reportes ciudadanos:** permite registrar fugas de agua, averías en tuberías y otros problemas relacionados con el servicio.

- **Notificaciones de suministro:** informa a los usuarios sobre los horarios y fechas de suministro de agua en su zona.

- **Identificación de zonas:** combina mecanismos de identificación para determinar la ubicación de los reportes y la zona de suministro.

- **Panel administrativo web:** permite gestionar la información de reportes e incidencias.

- **Gestión de incidencias:** facilita el seguimiento de los problemas reportados por los ciudadanos.



## Stack tecnológico



El proyecto utiliza una arquitectura cliente-servidor y un repositorio centralizado para facilitar el desarrollo colaborativo.



### Frontend móvil



- **Framework:** Flutter.

- **Lenguaje:** Dart.

- **Arquitectura:** Clean Architecture, organizada en las capas de Dominio, Datos y Presentación.

- **Programación asíncrona:** Future, async y await para el consumo de servicios y API REST.



### Backend



- **Lenguaje:** Java.

- **Framework:** Spring Boot.

- **Arquitectura:** arquitectura por capas y patrón Repository.

- **Comunicación:** API REST.



### Panel administrativo



- **Plataforma:** aplicación web.

- **Objetivo:** administración y seguimiento de reportes e incidencias.



### Base de datos e infraestructura



- **Base de datos:** PostgreSQL 16 para el entorno integrado de la API (`backend/`). El Compose heredado de la raíz conserva PostgreSQL 17 y la base `cuidagua_db`.

- **Contenedores:** Docker.

- **Orquestación:** Docker Compose.

- **Control de versiones:** Git y GitHub.



## Decisiones técnicas del proyecto



- El panel administrativo se desarrollará como una aplicación web.

- La identificación de zonas utilizará un enfoque combinado.

- Los horarios de suministro de agua serán administrados manualmente.

- La aplicación móvil se comunicará con el backend mediante una API REST.

- PostgreSQL almacenará la información de usuarios, reportes y datos relacionados con el suministro.



## Estructura del repositorio



La estructura actual del repositorio separa la aplicación Flutter, el backend y los recursos de base de datos y documentación:

```text
CuidAgua/
├── android/, ios/, web/, windows/, linux/, macos/
├── lib/                         # Código de la aplicación Flutter
├── test/                        # Pruebas de Flutter
├── backend/                     # API Spring Boot, Docker, Keycloak y migraciones Flyway
├── database/                    # Scripts SQL heredados y recursos de prueba
├── docs/                        # Decisiones y documentación técnica
├── .devcontainer/               # Configuración de entornos de desarrollo
├── docker-compose.yml           # Compose heredado de PostgreSQL 17 en la raíz
├── pubspec.yaml                 # Dependencias y configuración de Flutter
├── CONTRIBUTING.md
└── README.md
```

El panel administrativo y las interfaces se encuentran en desarrollo; consulta la estructura y el estado de cada módulo antes de asumir que una funcionalidad está terminada.



## Metodología de trabajo



El proyecto se desarrolla utilizando Scrum, con Sprints de dos semanas y un equipo de cinco integrantes.



Los roles están distribuidos de la siguiente manera:



- **Scrum Master / DevOps:** administración del repositorio, infraestructura Docker, integración de componentes y coordinación de las actividades Scrum.

- **Ingeniero de Datos:** diseño, modelado y administración de la base de datos PostgreSQL.

- **Desarrollador Backend:** implementación de la API REST con Java y Spring Boot.

- **Desarrollador Frontend (UI):** desarrollo de las interfaces móviles en Flutter bajo Clean Architecture.

- **Desarrollador de Integraciones Asíncronas:** implementación de la programación asíncrona en Dart e integración con la API REST.




## Flujo de trabajo con Git

El proyecto utiliza el modelo **Git Flow** para organizar el desarrollo colaborativo y controlar la integración de cambios mediante Git y GitHub.

### Ramas principales

- `main`: contiene las versiones estables del proyecto.
- `develop`: contiene la integración de las funcionalidades en desarrollo.

### Ramas de trabajo

- `feature/*`: desarrollo de nuevas funcionalidades. Se crean desde `develop` y se integran en `develop`.
- `fix/*`: corrección de errores durante el desarrollo. Se crean desde `develop` y se integran en `develop`.
- `docs/*`: modificaciones de documentación. Se crean desde `develop` y se integran en `develop`.
- `release/*`: preparación de versiones. Se crean desde `develop` y se integran en `main` y `develop`.
- `hotfix/*`: correcciones urgentes de versiones estables. Se crean desde `main` y se integran en `main` y `develop`.

### Reglas de integración

1. No realizar cambios directamente en `main` ni en `develop`.
2. Cada integrante debe trabajar en una rama correspondiente a su actividad.
3. Las ramas de funcionalidades, correcciones y documentación deben partir de `develop`.
4. Los cambios deben publicarse en GitHub y revisarse antes de integrarse.
5. Los Pull Requests de desarrollo deben dirigirse a `develop`.
6. Las versiones estables se incorporarán a `main`.
7. Las correcciones urgentes deberán incorporarse también a `develop`.

Para conocer los procedimientos detallados de creación, publicación e integración de ramas, consultar el archivo `CONTRIBUTING.md`.



## Configuración del entorno local



> **Importante:** los comandos `docker compose` ejecutados desde la raíz levantan únicamente el entorno heredado de PostgreSQL 17 (`cuidagua_db`). Para ejecutar la API integrada con PostgreSQL 16, Keycloak y Flyway, sigue las instrucciones de [`backend/README.md`](backend/README.md) y utiliza `backend/docker-compose.yml`. No levantes ambos Compose simultáneamente con sus puertos predeterminados: ambos publican PostgreSQL en `5432`.



### Requisitos previos



Antes de comenzar, es necesario contar con:



- Git.

- Docker Desktop con Docker Compose.

- Java y Maven (para el desarrollo del backend, cuando esté disponible).

- Flutter y Dart (para el desarrollo de la aplicación móvil).



En Windows se recomienda utilizar Docker Desktop con integración WSL 2.



### 1. Clonar el repositorio



```bash

git clone https://github.com/Sofi06ms/CuidAgua.git

cd CuidAgua

```



### 2. Crear el archivo de variables de entorno



Copiar el archivo de ejemplo:



```bash

cp .env.example .env

```



En Windows también se puede realizar esta copia manualmente.



Abrir el archivo `.env` y configurar una contraseña segura para PostgreSQL. Este archivo contiene información privada y no debe subirse al repositorio.



**Importante:** nunca compartir ni publicar el contenido del archivo `.env`.



### 3. Levantar PostgreSQL con Docker Compose



Ejecutar:



```bash

docker compose up -d

```



Este comando crea e inicia el contenedor de PostgreSQL utilizando la configuración definida en `docker-compose.yml`.



### 4. Verificar el estado del contenedor



Ejecutar:



```bash

docker compose ps

```



El contenedor `cuidagua_postgres` debe aparecer con estado `Up (healthy)`.



### 5. Detener los servicios



Para detener los contenedores sin eliminar los datos almacenados:



```bash

docker compose down

```



Para volver a iniciarlos:



```bash

docker compose up -d

```



**Importante:** no utilizar `docker compose down -v` salvo que se desee eliminar también el volumen de PostgreSQL y, con él, los datos almacenados.



## Configuración de la base de datos



La siguiente configuración corresponde exclusivamente al Compose heredado de la raíz; **no es la base de datos que utiliza la API integrada del backend**. La API utiliza PostgreSQL 16, la base `cuidagua` y migraciones Flyway. Consulta [`docs/DECISIONES_TECNICAS.md`](docs/DECISIONES_TECNICAS.md) y [`backend/README.md`](backend/README.md) para el entorno integrado.



Los parámetros iniciales de PostgreSQL son:



| Parámetro | Valor |

|---|---|

| Imagen Docker | postgres:17 |

| Base de datos | cuidagua_db |

| Usuario | cuidagua_user |

| Puerto | 5432 |

| Contenedor | cuidagua_postgres |

| Volumen | postgres_data |



Las credenciales se obtienen del archivo `.env` de cada integrante.



## Documentación adicional



- `CONTRIBUTING.md`: normas para contribuir al repositorio.

- `docs/DECISIONES_TECNICAS.md`: decisiones técnicas y arquitectónicas del proyecto.

- `.env.example`: plantilla de variables de entorno necesarias para PostgreSQL.



---



**CuidAgua — Tecnología al servicio de una mejor gestión del agua.** 💧

