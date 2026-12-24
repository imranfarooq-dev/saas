#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

IMAGE_REF="${1:-saas:ci}"

echo "Building Docker image: ${IMAGE_REF}"
docker build -t "${IMAGE_REF}" .
echo "Built ${IMAGE_REF}"
