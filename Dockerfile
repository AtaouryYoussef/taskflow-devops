# Étape 1 : compiler l'application
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
# Les tests ont déjà été exécutés par le pipeline
RUN mvn -B -q package -DskipTests

# Étape 2 : image finale légère, sans Maven ni code source
FROM eclipse-temurin:21-jre-alpine
RUN apk upgrade --no-cache && adduser -D -H -u 10001 app
WORKDIR /app
COPY --from=build /build/target/taskflow.jar app.jar
ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION} \
    JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=45 -XX:+UseSerialGC"
# Utilisateur non root
USER 10001
EXPOSE 8080 8081
ENTRYPOINT ["java", "-jar", "app.jar"]
