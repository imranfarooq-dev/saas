#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f .env ]]; then
  echo "No .env found; copying .env.example -> .env"
  cp .env.example .env
fi

echo "Starting the stack (building the api image if needed)..."
docker compose up -d --build

echo "Services:"
docker compose ps
