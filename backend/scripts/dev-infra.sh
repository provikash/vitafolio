#!/usr/bin/env bash
set -euo pipefail

# Starts local PostgreSQL 16 and Mailpit containers for Vitafolio development.
# Uses `docker compose` when available, otherwise falls back to `docker run`.

if docker compose version >/dev/null 2>&1; then
  docker compose up -d
  exit 0
fi

if ! docker volume inspect vitafolio_pgdata >/dev/null 2>&1; then
  docker volume create vitafolio_pgdata >/dev/null
fi

if docker ps -a --format '{{.Names}}' | grep -qx 'vitafolio-postgres'; then
  docker start vitafolio-postgres >/dev/null
else
  docker run -d \
    --name vitafolio-postgres \
    --restart unless-stopped \
    -e POSTGRES_USER=vitafolio \
    -e POSTGRES_PASSWORD=vitafolio_dev \
    -e POSTGRES_DB=vitafolio \
    -p 5432:5432 \
    -v vitafolio_pgdata:/var/lib/postgresql/data \
    postgres:16-alpine >/dev/null
fi

if docker ps -a --format '{{.Names}}' | grep -qx 'vitafolio-mailpit'; then
  docker start vitafolio-mailpit >/dev/null
else
  docker run -d \
    --name vitafolio-mailpit \
    --restart unless-stopped \
    -p 1025:1025 \
    -p 8025:8025 \
    axllent/mailpit:latest >/dev/null
fi

echo "Postgres running on localhost:5432 and Mailpit UI on http://localhost:8025"
