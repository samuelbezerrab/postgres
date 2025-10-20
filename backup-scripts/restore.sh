#!/bin/bash

# PostgreSQL PITR Restore Script
# This script restores from a base backup to a specific point in time

set -e

BACKUP_DIR="/var/lib/postgresql/backups"
WAL_DIR="/var/lib/postgresql/wal"
PGDATA="/var/lib/postgresql/data"

# Function to show usage
usage() {
    echo "Usage: $0 <backup_name> [target_time]"
    echo "  backup_name: Name of the base backup directory (e.g., base_backup_20231201_120000)"
    echo "  target_time: Target recovery time in PostgreSQL format (optional)"
    echo "               Format: 'YYYY-MM-DD HH:MM:SS' or 'YYYY-MM-DD HH:MM:SS.ffffff'"
    echo ""
    echo "Examples:"
    echo "  $0 base_backup_20231201_120000"
    echo "  $0 base_backup_20231201_120000 '2023-12-01 14:30:00'"
    exit 1
}

# Check arguments
if [ $# -lt 1 ]; then
    usage
fi

BACKUP_NAME="$1"
TARGET_TIME="$2"
BACKUP_PATH="$BACKUP_DIR/$BACKUP_NAME"

# Check if backup exists
if [ ! -d "$BACKUP_PATH" ]; then
    echo "Error: Backup directory '$BACKUP_PATH' not found"
    echo "Available backups:"
    ls -la "$BACKUP_DIR" | grep base_backup
    exit 1
fi

echo "Starting PostgreSQL PITR restore at $(date)"
echo "Backup: $BACKUP_NAME"
if [ -n "$TARGET_TIME" ]; then
    echo "Target time: $TARGET_TIME"
fi

# Stop PostgreSQL if running
echo "Stopping PostgreSQL..."
pg_ctl stop -D "$PGDATA" || true

# Remove current data directory
echo "Removing current data directory..."
rm -rf "$PGDATA"

# Restore base backup
echo "Restoring base backup..."
mkdir -p "$PGDATA"
tar -xzf "$BACKUP_PATH/base.tar.gz" -C "$PGDATA"
tar -xzf "$BACKUP_PATH/pg_wal.tar.gz" -C "$PGDATA"

# Create recovery configuration
echo "Creating recovery configuration..."
cat > "$PGDATA/recovery.conf" << EOF
# Recovery configuration for PITR
restore_command = 'cp $WAL_DIR/%f %p'
recovery_target_time = '$TARGET_TIME'
recovery_target_action = 'promote'
EOF

# If no target time specified, remove the recovery_target_time line
if [ -z "$TARGET_TIME" ]; then
    sed -i '/recovery_target_time/d' "$PGDATA/recovery.conf"
fi

# Start PostgreSQL in recovery mode
echo "Starting PostgreSQL in recovery mode..."
pg_ctl start -D "$PGDATA" -l "$PGDATA/recovery.log"

# Wait for recovery to complete
echo "Waiting for recovery to complete..."
while [ -f "$PGDATA/recovery.conf" ]; do
    sleep 5
    echo "Recovery in progress..."
done

echo "PITR restore completed successfully at $(date)"
echo "PostgreSQL is now running with recovered data"
