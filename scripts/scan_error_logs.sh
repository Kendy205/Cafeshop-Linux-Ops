#!/bin/bash
set -euo pipefail

# ==============================================================================
# CafeShop Error Log Scanner
# Scans Nginx access/error logs and ASP.NET Core backend container logs (last 24h)
# ==============================================================================

BACKEND_CONTAINER="${BACKEND_CONTAINER:-cafeshop_backend}"
NGINX_ACCESS_LOG="${NGINX_ACCESS_LOG:-/var/log/nginx/access.log}"
NGINX_ERROR_LOG="${NGINX_ERROR_LOG:-/var/log/nginx/error.log}"
TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")

echo "=== Error Log Scan [$TIMESTAMP] ==="

echo ""
echo "--- 1. Nginx HTTP 5xx Responses (last 20) ---"
if [ -r "$NGINX_ACCESS_LOG" ]; then
  grep -E '" 5[0-9]{2} ' "$NGINX_ACCESS_LOG" | tail -n 20 || echo "No 5xx errors found."
else
  echo "[INFO] Cannot read $NGINX_ACCESS_LOG (try running with sudo)."
fi

echo ""
echo "--- 2. Nginx Error Log (last 20 lines) ---"
if [ -r "$NGINX_ERROR_LOG" ]; then
  tail -n 20 "$NGINX_ERROR_LOG" || true
else
  echo "[INFO] Cannot read $NGINX_ERROR_LOG (try running with sudo)."
fi

echo ""
echo "--- 3. Backend Container Errors/Exceptions (last 24h) ---"
if docker ps --format '{{.Names}}' | grep -qx "$BACKEND_CONTAINER"; then
  docker logs --since 24h "$BACKEND_CONTAINER" 2>&1 \
    | grep -iE "fail:|error|exception|unhandled" \
    | tail -n 30 || echo "No backend errors found in last 24h."
else
  echo "[WARNING] Container $BACKEND_CONTAINER is not running!"
fi
