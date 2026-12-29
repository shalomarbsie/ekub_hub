# Multi-stage build for Ekub Hub Dart Shelf REST service (Render HTTPS deploy)
FROM dart:stable AS build

WORKDIR /app

# Resolve dependencies first for better Docker layer caching.
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get

# Copy source and compile to a fast native AOT executable.
COPY bin ./bin
COPY lib ./lib
RUN dart compile exe bin/server.dart -o bin/server

# Minimal runtime image with CA certificates for HTTPS (Firestore & Gemini API).
FROM debian:bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=build /app/bin/server /app/bin/server

ENV HOST=0.0.0.0
ENV PORT=8080
EXPOSE 8080

CMD ["/app/bin/server"]
