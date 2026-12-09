# Imagen de la API de CuidAgua. No hace falta tener Java ni Maven instalados.
#
#   docker build -t cuidagua-api .            (desde la carpeta backend)
#
# Normalmente se usa a través de docker-compose.yml: docker compose up --build

# ---------- Etapa 1: compilar con Maven y Java 21 ----------
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build

# Primero solo el pom.xml: así las dependencias quedan en una capa que Docker reutiliza
# mientras no cambie el pom, y recompilar el código es mucho más rápido.
COPY pom.xml .
COPY src ./src
# Las pruebas se corren aparte (mvn test / mvn verify); aquí solo se empaqueta el .jar.
# Maven Central puede limitar temporalmente las descargas (HTTP 429); se reintenta
# la compilación para tolerar fallos transitorios del repositorio de dependencias.
RUN for attempt in 1 2 3 4; do \
      mvn -B -q -Dmaven.wagon.http.retryHandler.count=5 package -DskipTests && exit 0; \
      echo "Maven build attempt ${attempt} failed; retrying after a short delay..." >&2; \
      sleep $((attempt * 10)); \
    done; \
    echo "Maven build failed after 4 attempts." >&2; \
    exit 1

# ---------- Etapa 2: ejecutar con un JRE 21 ----------
FROM eclipse-temurin:21-jre
WORKDIR /app

# curl se usa exclusivamente para comprobar el endpoint real de salud de Spring Boot.
# Se instala antes de cambiar al usuario sin privilegios.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system cuidagua \
    && useradd --system --gid cuidagua cuidagua

COPY --from=build /build/target/*.jar /app/cuidagua-api.jar

ENV TZ=America/Mexico_City
USER cuidagua
EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/cuidagua-api.jar"]
