#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "Pulling the latest images..."
docker compose pull --ignore-pull-failures

echo "(Re)starting the stack..."
docker compose up -d --remove-orphans

echo "Pruning unused images..."
docker image prune -f

echo "Services:"
docker compose ps
