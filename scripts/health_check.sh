#!/bin/bash
set -euo pipefail

# ==============================================================================
# CafeShop Server Health Check Script
# Checks Disk, RAM, Docker container status, and HTTPS endpoint availability.
# Optional: Set TELEGRAM_BOT_TOKEN & TELEGRAM_CHAT_ID for instant alerts.
# ==============================================================================

TARGET_URL="${TARGET_URL:-https://buithanhtung.tech}"
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"
RAM_THRESHOLD="${RAM_THRESHOLD:-85}"

DISK_USAGE=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
MEM_USAGE=$(free | awk '/Mem:/ {printf("%.0f", $3/$2 * 100)}')
EXITED_CONTAINERS=$(docker ps -a --filter "status=exited" --format "{{.Names}}" | tr '\n' ' ')
HTTP_STATUS=$(curl -sk -o /dev/null -w "%{http_code}" --max-time 10 "$TARGET_URL" || echo "000")

TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")
ALERTS=""

echo "=== Health Check [$TIMESTAMP] ==="
echo "Disk Usage (/) : ${DISK_USAGE}%"
echo "RAM Usage      : ${MEM_USAGE}%"
echo "HTTPS Status   : ${HTTP_STATUS} ($TARGET_URL)"

if [ "$DISK_USAGE" -ge "$DISK_THRESHOLD" ]; then
  ALERTS="${ALERTS}\n[WARNING] Disk usage high: ${DISK_USAGE}% (threshold ${DISK_THRESHOLD}%)"
fi

if [ "$MEM_USAGE" -ge "$RAM_THRESHOLD" ]; then
  ALERTS="${ALERTS}\n[WARNING] RAM usage high: ${MEM_USAGE}% (threshold ${RAM_THRESHOLD}%)"
fi

if [ -n "${EXITED_CONTAINERS// /}" ]; then
  ALERTS="${ALERTS}\n[ALERT] Exited containers detected: ${EXITED_CONTAINERS}"
fi

if [ "$HTTP_STATUS" != "200" ] && [ "$HTTP_STATUS" != "301" ] && [ "$HTTP_STATUS" != "302" ]; then
  ALERTS="${ALERTS}\n[CRITICAL] $TARGET_URL returned HTTP $HTTP_STATUS"
fi

if [ -n "$ALERTS" ]; then
  echo -e "$ALERTS"
  if [ -n "${TELEGRAM_BOT_TOKEN:-}" ] && [ -n "${TELEGRAM_CHAT_ID:-}" ]; then
    MESSAGE="🚨 CafeShop VPS Alert ($TIMESTAMP):$ALERTS"
    curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
      -d chat_id="${TELEGRAM_CHAT_ID}" \
      --data-urlencode "text=${MESSAGE}" >/dev/null || true
  fi
else
  echo "[OK] All systems healthy."
fi
