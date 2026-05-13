#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cleanup() {
  "$root/scripts/down.sh" >/dev/null 2>&1 || true
}
trap cleanup EXIT

"$root/scripts/up.sh" >/dev/null

wait_for_http() {
  local proxy_url="$1"
  local target_url="$2"
  local expected="$3"

  for _ in $(seq 1 60); do
    if body="$(curl -fsS -x "$proxy_url" "$target_url" 2>/dev/null)"; then
      if printf '%s' "$body" | grep -q "$expected"; then
        return 0
      fi
    fi
    sleep 1
  done
  echo "timed out waiting for $proxy_url -> $target_url" >&2
  return 1
}

wait_for_direct_http() {
  local ports=("$@")
  for port in "${ports[@]}"; do
    for _ in $(seq 1 60); do
      if body="$(curl -fsS "http://127.0.0.1:${port}" 2>/dev/null)"; then
        if printf '%s' "$body" | grep -q "Campus Intranet Demo"; then
          break
        fi
      fi
      sleep 1
    done
    if ! body="$(curl -fsS "http://127.0.0.1:${port}" 2>/dev/null)"; then
      echo "timed out waiting for direct edge port ${port}" >&2
      return 1
    fi
    if ! printf '%s' "$body" | grep -q "Campus Intranet Demo"; then
      echo "unexpected body from direct edge port ${port}" >&2
      return 1
    fi
  done
}

wait_for_direct_http 20081 20082
wait_for_http "http://127.0.0.1:18080" "http://campus-web:8080" "Campus Intranet Demo"

docker compose -f "$root/compose/center/docker-compose.yml" stop center-gost >/dev/null
docker compose -f "$root/compose/center/docker-compose.yml" start center-gost >/dev/null
wait_for_direct_http 20081 20082
wait_for_http "http://127.0.0.1:18080" "http://campus-web:8080" "Campus Intranet Demo"

docker compose -f "$root/compose/edge/docker-compose.yml" stop edge-1 >/dev/null
wait_for_http "http://127.0.0.1:18080" "http://campus-web:8080" "Campus Intranet Demo"
wait_for_direct_http 20082

docker compose -f "$root/compose/edge/docker-compose.yml" start edge-1 >/dev/null
wait_for_direct_http 20081 20082
wait_for_http "http://127.0.0.1:18080" "http://campus-web:8080" "Campus Intranet Demo"

echo "experiment verification passed"
