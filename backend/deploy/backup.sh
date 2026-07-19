#!/usr/bin/env bash
# Daily Postgres backup for the single-VM deploy (see backend/deploy/README.md).
# Dumps the pos_postgres container's database to a gzipped file and prunes
# anything older than 14 days. This alone only protects against accidental
# deletes/corruption, not VM loss — periodically copy the contents of
# BACKUP_DIR off the VM (e.g. Oracle Object Storage, scp) for real
# disaster-recovery coverage.
#
# Install: sudo cp backup.sh /opt/pos-backups/backup.sh && sudo chmod +x /opt/pos-backups/backup.sh
# Schedule: sudo crontab -e
#   0 3 * * * /opt/pos-backups/backup.sh >> /var/log/pos-backup.log 2>&1

set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-/opt/pos-backups}"
CONTAINER="${CONTAINER:-pos_postgres}"
DB_USERNAME="${DB_USERNAME:-postgres}"
DB_NAME="${DB_NAME:-pos_db}"
RETAIN_DAYS="${RETAIN_DAYS:-14}"

mkdir -p "$BACKUP_DIR"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
docker exec "$CONTAINER" pg_dump -U "$DB_USERNAME" "$DB_NAME" \
  | gzip > "$BACKUP_DIR/pos_db_$TIMESTAMP.sql.gz"

find "$BACKUP_DIR" -name 'pos_db_*.sql.gz' -mtime "+$RETAIN_DAYS" -delete
