#!/usr/bin/env bash
# Сервіс shop-status для ДЗ 4 (Заняття 4 · Linux: адміністрування + systemd).
# Працює на передньому плані під systemd, раз на 30 с оновлює $SHOP_ROOT/status.json
# і ловить SIGTERM для коректного завершення з кодом 0.
set -euo pipefail

SHOP_ROOT="${SHOP_ROOT:-/srv/shop/www}"
INTERVAL="${SHOP_INTERVAL:-30}"
OUT="$SHOP_ROOT/status.json"
TMP="$SHOP_ROOT/.status.json.tmp.$$"

cleanup() {
  rm -f "$TMP" 2>/dev/null || true
}

on_stop() {
  echo "shop-status: отримано сигнал завершення, виходжу коректно (код 0)"
  cleanup
  exit 0
}

trap on_stop TERM INT
trap cleanup EXIT

USER_NAME=$(id -un)
HOST_NAME=$(hostname)

echo "shop-status: старт (user=$USER_NAME, pid=$$, root=$SHOP_ROOT, interval=${INTERVAL}s)"

while true; do
  if [[ ! -d "$SHOP_ROOT" ]]; then
    echo "shop-status: каталог $SHOP_ROOT не існує" >&2
    exit 1
  fi

  if [[ ! -w "$SHOP_ROOT" ]]; then
    echo "shop-status: немає права запису в $SHOP_ROOT для користувача $USER_NAME" >&2
    exit 1
  fi

  TS=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
  EPOCH=$(date +%s)

  if ! printf '{"service":"shop-status","status":"ok","user":"%s","host":"%s","pid":%d,"updated_at":"%s","epoch":%d}\n' \
    "$USER_NAME" "$HOST_NAME" "$$" "$TS" "$EPOCH" > "$TMP" 2>/dev/null; then
    echo "shop-status: немає права запису в $SHOP_ROOT для користувача $USER_NAME" >&2
    exit 1
  fi

  chmod 644 "$TMP" 2>/dev/null || true
  if ! mv -f "$TMP" "$OUT" 2>/dev/null; then
    echo "shop-status: немає права запису в $SHOP_ROOT для користувача $USER_NAME" >&2
    exit 1
  fi

  echo "shop-status: оновлено $OUT ($TS, user=$USER_NAME, pid=$$)"

  # Фоновий sleep + wait дає змогу миттєво обробити SIGTERM без очікування 30 с.
  sleep "$INTERVAL" &
  wait $! || true
done
