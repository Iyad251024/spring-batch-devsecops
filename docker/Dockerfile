# Stage 1: BUILD
FROM eclipse-temurin:17-jdk-alpine AS builder

LABEL stage=builder

WORKDIR /build

# Copier les fichiers de build
COPY pom.xml .
COPY src ./src

# Installer Maven et builder l'application
RUN apk add --no-cache maven && \
    mvn clean package -DskipTests -q && \
    ls -la target/

# Stage 2: EXTRACT (optionnel pour optimiser le démarrage)
FROM eclipse-temurin:17-jdk-alpine AS extractor

WORKDIR /extract

# Copier le JAR du stage builder
COPY --from=builder /build/target/*.jar app.jar

# Extraire le JAR Spring Boot
RUN jar xf app.jar && \
    rm app.jar

# Stage 3: RUNTIME
FROM eclipse-temurin:17-jre-alpine

LABEL maintainer="DevSecOps Team"
LABEL description="Spring Batch Application - DevSecOps"
LABEL version="1.0.0"

# Variables d'environnement
ENV APP_HOME=/app \
    JAVA_OPTS="-XX:+UseG1GC -XX:MaxGCPauseMillis=200 -XX:+ParallelRefProcEnabled -XX:+DisableExplicitGC" \
    SPRING_PROFILES_ACTIVE=prod

WORKDIR ${APP_HOME}

# Créer l'utilisateur non-root
RUN addgroup -g 1000 batch && \
    adduser -D -u 1000 -G batch batch

# Copier les fichiers extraits du stage extractor
COPY --from=extractor --chown=batch:batch /extract/BOOT-INF/lib ./lib
COPY --from=extractor --chown=batch:batch /extract/BOOT-INF/classes ./
COPY --from=extractor --chown=batch:batch /extract/META-INF ./META-INF

# Rendre l'utilisateur batch propriétaire
RUN chown -R batch:batch ${APP_HOME}

# Healthcheck
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/actuator/health || exit 1

# Switch to non-root user
USER batch

# Expose port
EXPOSE 8080

# Command d'exécution
ENTRYPOINT ["sh", "-c", "java ${JAVA_OPTS} -cp .:lib/* com.batch.Application"]
