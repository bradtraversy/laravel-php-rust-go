# syntax=docker/dockerfile:1

FROM node:24.21.0-trixie-slim AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM golang:1.27.4-trixie AS server
WORKDIR /app
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download
COPY . .
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go build -trimpath -o /usr/local/bin/chirper .

FROM debian:trixie-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl tini \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 1000 app
WORKDIR /app
COPY --from=server /usr/local/bin/chirper ./chirper
COPY --from=assets /app/public ./public
COPY docker/start.sh ./start.sh
RUN install -d -o app -g app storage

ENV APP_NAME=Chirper \
    APP_ENV=production \
    APP_DEBUG=false \
    SERVER_HOST=0.0.0.0 \
    SERVER_PORT=8002 \
    LOG_CHANNEL=stderr \
    DATABASE_URL=sqlite:storage/database.sqlite \
    SESSION_DRIVER=database \
    CACHE_STORE=database \
    QUEUE_CONNECTION=database \
    MAIL_MAILER=log \
    INERTIA_SSR=false

USER app
EXPOSE 8002
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s CMD curl -fsS http://127.0.0.1:8002/up || exit 1
ENTRYPOINT ["tini", "--"]
CMD ["./start.sh"]
