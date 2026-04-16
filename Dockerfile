# Build stage
FROM maven:3.9.6-eclipse-temurin-21-alpine AS build
WORKDIR /app
COPY application/pom.xml .
COPY application/mvnw .
COPY application/.mvn .mvn
COPY application/src src
RUN ./mvnw clean package -DskipTests

# Run stage
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Download Application Insights Java Agent
ADD https://github.com/microsoft/ApplicationInsights-Java/releases/download/3.5.1/applicationinsights-agent-3.5.1.jar applicationinsights-agent.jar

COPY --from=build /app/target/*.jar app.jar
EXPOSE 8080

# Use the Application Insights agent
ENTRYPOINT ["java", "-javaagent:applicationinsights-agent.jar", "-jar", "app.jar"]
