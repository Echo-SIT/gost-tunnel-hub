#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

docker network inspect gost-hub-net >/dev/null 2>&1 || docker network create gost-hub-net >/dev/null

run_compose() {
  local compose_file="$1"
  local output

  if ! output="$(docker compose -f "$compose_file" up -d --no-build 2>&1)"; then
    printf '%s\n' "$output" >&2
    return 1
  fi
}

run_compose "$root/compose/center/docker-compose.yml"
run_compose "$root/compose/edge/docker-compose.yml"
