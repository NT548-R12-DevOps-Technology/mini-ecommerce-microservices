# =========================
# Build stage
# =========================
FROM maven:3.9.6-eclipse-temurin-17 AS build
WORKDIR /app

# Cache dependency
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 mvn -B dependency:go-offline

# Copy source sau
COPY src ./src
RUN --mount=type=cache,target=/root/.m2 mvn -B package -DskipTests

# =========================
# Runtime stage
# =========================
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

RUN apk --no-cache upgrade && \
    addgroup -S app && adduser -S app -G app

COPY --from=build --chown=app:app /app/target/*.jar app.jar
USER app

EXPOSE 8080
ENTRYPOINT ["java","-jar","app.jar"]
