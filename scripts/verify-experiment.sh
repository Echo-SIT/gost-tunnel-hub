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

wait_for_socks5() {
  local proxy_url="$1"
  local target_url="$2"
  local expected="$3"

  for _ in $(seq 1 60); do
    if body="$(curl -fsS --socks5-hostname "$proxy_url" "$target_url" 2>/dev/null)"; then
      if printf '%s' "$body" | grep -q "$expected"; then
        return 0
      fi
    fi
    sleep 1
  done

  echo "timed out waiting for $proxy_url -> $target_url" >&2
  return 1
}

for port in 20081 20082 20083; do
  wait_for_http "http://127.0.0.1:${port}" "http://campus-web:8080" "Campus Intranet Demo"
done

for port in 21081 21082 21083; do
  wait_for_socks5 "127.0.0.1:${port}" "http://campus-web:8080" "Campus Intranet Demo"
done

wait_for_http "http://127.0.0.1:18080" "http://campus-web:8080" "Campus Intranet Demo"
wait_for_socks5 "127.0.0.1:18081" "http://campus-web:8080" "Campus Intranet Demo"

echo "experiment verification passed"
