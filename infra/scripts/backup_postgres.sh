#!/usr/bin/env bash
set -euo pipefail

BACKUP_DIR="/var/backups/mindcheck"
RETENTION_DAYS=14
CONTAINER_NAME="mindcheck_postgres"
DB_USER="${POSTGRES_USER:-mindcheck}"
DB_NAME="${POSTGRES_DB:-mindcheck_campus}"
STAMP="$(date +%Y%m%d_%H%M%S)"
OUT_FILE="${BACKUP_DIR}/mindcheck_${STAMP}.dump"

mkdir -p "${BACKUP_DIR}"
docker exec "${CONTAINER_NAME}" pg_dump -U "${DB_USER}" -d "${DB_NAME}" -Fc -Z 9 > "${OUT_FILE}"

# Tự động xóa bản sao lưu cũ hơn 14 ngày để tiết kiệm ổ SSD 100GB
find "${BACKUP_DIR}" -type f -name "mindcheck_*.dump" -mtime +${RETENTION_DAYS} -delete

echo "[$(date -Iseconds)] Backup OK -> ${OUT_FILE} ($(du -h "${OUT_FILE}" | cut -f1))"