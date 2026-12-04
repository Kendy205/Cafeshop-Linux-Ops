#!/bin/bash
set -euo pipefail

# ==============================================================================
# CafeShop Automated MySQL Backup Script (7-day retention)
# Reads credentials from CafeShop .env file without hardcoding secrets.
# ==============================================================================

ENV_FILE="${ENV_FILE:-/home/ubuntu/CafeShop/.env}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/cafeshop}"
CONTAINER_NAME="${CONTAINER_NAME:-cafeshop_mysql}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"

if [ ! -f "$ENV_FILE" ]; then
  echo "[ERROR] .env file not found at $ENV_FILE"
  exit 1
fi

# Load MYSQL_ROOT_PASSWORD and MYSQL_DATABASE from .env safely
MYSQL_ROOT_PASSWORD=$(grep -E '^MYSQL_ROOT_PASSWORD=' "$ENV_FILE" | head -n1 | cut -d '=' -f2- | tr -d '\r')
DB_NAME=$(grep -E '^MYSQL_DATABASE=' "$ENV_FILE" | head -n1 | cut -d '=' -f2- | tr -d '\r')
DB_NAME="${DB_NAME:-CafeShopDB}"

if [ -z "$MYSQL_ROOT_PASSWORD" ]; then
  echo "[ERROR] MYSQL_ROOT_PASSWORD is empty in $ENV_FILE"
  exit 1
fi

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILE="$BACKUP_DIR/backup_${DB_NAME}_${TIMESTAMP}.sql.gz"

mkdir -p "$BACKUP_DIR"

docker exec "$CONTAINER_NAME" mysqldump \
  -u root -p"$MYSQL_ROOT_PASSWORD" \
  --single-transaction --routines --triggers "$DB_NAME" \
  | gzip > "$BACKUP_FILE"

# Remove backups older than RETENTION_DAYS
find "$BACKUP_DIR" -type f -name "*.sql.gz" -mtime +"$RETENTION_DAYS" -delete

FILE_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Backup succeeded: $BACKUP_FILE ($FILE_SIZE)"
