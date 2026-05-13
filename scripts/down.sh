#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

docker compose -f "$root/compose/edge/docker-compose.yml" down --remove-orphans || true
docker compose -f "$root/compose/center/docker-compose.yml" down --remove-orphans || true
