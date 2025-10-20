#!/bin/bash

# PostgreSQL PITR Backup Script
# This script creates base backups and manages WAL archiving

set -e

BACKUP_DIR="/var/lib/postgresql/backups"
WAL_DIR="/var/lib/postgresql/wal"
PGDATA="/var/lib/postgresql/data"
DATE=$(date +%Y%m%d_%H%M%S)

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

echo "Starting PostgreSQL backup at $(date)"

# Create base backup
pg_basebackup \
    -h postgres \
    -U postgres \
    -D "$BACKUP_DIR/base_backup_$DATE" \
    -Ft \
    -z \
    -P \
    -W

echo "Base backup completed: base_backup_$DATE"

# Create a backup manifest
cat > "$BACKUP_DIR/base_backup_$DATE/backup_manifest.txt" << EOF
Backup Type: Base Backup
Created: $(date)
Backup Directory: base_backup_$DATE
WAL Directory: $WAL_DIR
PostgreSQL Version: $(pg_config --version)
EOF

echo "Backup manifest created"

# Clean up old backups (keep last 7 days)
find "$BACKUP_DIR" -name "base_backup_*" -type d -mtime +7 -exec rm -rf {} \;

echo "Backup completed successfully at $(date)"
