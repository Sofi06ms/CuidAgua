# Etapa de compilación: Java 21 + Maven
FROM maven:3.9.9-eclipse-temurin-21 AS build

WORKDIR /workspace

# Copiar primero dependencias para aprovechar la caché de Docker
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

# Compilar la API
COPY src ./src
RUN mvn -B clean package -DskipTests

# Etapa de ejecución: imagen JRE más ligera
FROM eclipse-temurin:21-jre

WORKDIR /app

# Ejecutar con un usuario sin privilegios
RUN groupadd --system app && useradd --system --gid app app

COPY --from=build /workspace/target/cuidagua-api-0.1.0-SNAPSHOT.jar /app/cuidagua-api.jar

USER app

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/cuidagua-api.jar"]
