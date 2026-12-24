#!/usr/bin/env bash
set -euo pipefail

HOST="${1:-127.0.0.1}"
PORT="${2:-${API_PORT:-3000}}"
URL="http://${HOST}:${PORT}/health"

echo "Checking ${URL}"
STATUS="$(curl -fsS -o /dev/null -w '%{http_code}' "${URL}")"

if [[ "${STATUS}" == "200" ]]; then
  echo "Healthy (HTTP ${STATUS})"
  exit 0
fi

echo "Unhealthy (HTTP ${STATUS})"
exit 1
