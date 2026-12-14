# Imagen de ejecución de la API de CuidAgua.
# Construcción desde esta carpeta: docker build -t cuidagua-api .
# El entorno integrado se levanta con: docker compose up --build

# ---------- Etapa 1: compilación con Maven y Java 21 ----------
FROM maven:3.9.9-eclipse-temurin-21 AS build
WORKDIR /build

# Separar dependencias del código fuente permite reutilizar la caché de Docker.
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

COPY src ./src
# Las pruebas se ejecutan en Backend CI (mvn verify), no durante el empaquetado.
RUN mvn -B -q package -DskipTests

# ---------- Etapa 2: ejecución con JRE 21 ----------
FROM eclipse-temurin:21-jre
WORKDIR /app

# curl es necesario para el healthcheck definido en backend/docker-compose.yml.
# Se instala antes de cambiar al usuario sin privilegios.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system cuidagua \
    && useradd --system --gid cuidagua --no-create-home cuidagua

COPY --from=build /build/target/*.jar /app/cuidagua-api.jar

ENV TZ=America/Mexico_City
USER cuidagua
EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/cuidagua-api.jar"]
