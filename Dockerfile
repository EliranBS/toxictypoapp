# syntax=docker/dockerfile:1

# Build the Spring Boot application with Maven and Java 8.
FROM maven:3.8.8-eclipse-temurin-8 AS build

WORKDIR /workspace

# Copy Maven metadata first so dependency downloads can be cached between builds.
COPY pom.xml mvnw ./
COPY .mvn .mvn

# Ensure the Maven wrapper can be executed inside Linux containers.
RUN chmod +x mvnw

# Copy application sources and build the runnable Spring Boot jar.
COPY src src
RUN ./mvnw -B verify

# Run the application with a lightweight Java 8 runtime image.
FROM amazoncorretto:8-alpine-jre

WORKDIR /app

# Copy only the final Spring Boot jar and the container entrypoint.
COPY --from=build /workspace/target/*.jar /app/toxictypoapp.jar
COPY entrypoint.sh /app/entrypoint.sh

# Ensure the entrypoint can be executed inside Linux containers.
RUN chmod +x /app/entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/app/entrypoint.sh"]
