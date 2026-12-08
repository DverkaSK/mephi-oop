# syntax=docker/dockerfile:1

# ---------- build stage: JDK + Gradle Wrapper, собираем дистрибутив ----------
FROM eclipse-temurin:21-jdk AS build
WORKDIR /workspace

# Сначала только файлы сборки: слой с зависимостями кешируется,
# пока не меняются build.gradle / libs.versions.toml
COPY gradlew settings.gradle build.gradle ./
COPY gradle ./gradle
RUN chmod +x gradlew && ./gradlew dependencies --no-daemon -q > /dev/null

COPY config ./config
COPY src ./src
# Тесты и Checkstyle выполняются в джобе build пайплайна, здесь только сборка
RUN ./gradlew installDist --no-daemon

# ---------- runtime stage: только JRE и собранное приложение ----------
FROM eclipse-temurin:21-jre-alpine

LABEL org.opencontainers.image.title="mephi-oop" \
      org.opencontainers.image.description="Консольное приложение для учёта личных финансов" \
      org.opencontainers.image.source="https://github.com/DverkaSK/mephi-oop"

RUN addgroup -S app && adduser -S -G app app \
    && mkdir /data && chown app:app /data

WORKDIR /app
COPY --from=build /workspace/build/install/mephi-oop/ ./

USER app
VOLUME /data

ENTRYPOINT ["/app/bin/mephi-oop"]
CMD ["/data"]
