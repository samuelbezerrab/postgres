# PostgreSQL Docker Compose with PITR

This setup provides PostgreSQL with Point-in-Time Recovery (PITR) capabilities using Docker Compose.

## Features

- PostgreSQL 15 Alpine
- WAL archiving for PITR
- Base backup functionality
- Automated backup scripts
- Point-in-time recovery scripts

## Quick Start

1. Start PostgreSQL:
```bash
docker-compose up -d
```

2. Stop PostgreSQL:
```bash
docker-compose down
```

## PITR Operations

### Creating a Base Backup

```bash
# Run backup service
docker-compose --profile backup run --rm postgres_backup /backup-scripts/backup.sh
```

### Restoring to a Point in Time

```bash
# List available backups
docker-compose --profile backup run --rm postgres_backup ls -la /var/lib/postgresql/backups

# Restore to latest available time
docker-compose --profile backup run --rm postgres_backup /backup-scripts/restore.sh base_backup_YYYYMMDD_HHMMSS

# Restore to specific time
docker-compose --profile backup run --rm postgres_backup /backup-scripts/restore.sh base_backup_YYYYMMDD_HHMMSS '2023-12-01 14:30:00'
```

## Configuration

### PostgreSQL Settings

- **WAL Level**: `replica` (enables WAL archiving)
- **Archive Mode**: `on`
- **Archive Command**: Copies WAL files to `/var/lib/postgresql/wal/`
- **WAL Keep Size**: 1GB
- **Checkpoint Timeout**: 15 minutes

### Volumes

- `postgres_data`: Main database files
- `postgres_wal`: WAL archive files
- `postgres_backups`: Base backup files

## Backup Strategy

1. **WAL Archiving**: Continuous archiving of WAL files
2. **Base Backups**: Regular full backups using `pg_basebackup`
3. **Retention**: Backups older than 7 days are automatically cleaned up

## Recovery Process

1. Stop PostgreSQL
2. Restore base backup
3. Configure recovery parameters
4. Start PostgreSQL in recovery mode
5. PostgreSQL replays WAL files until target time

## Monitoring

Check PostgreSQL logs:
```bash
docker-compose logs postgres
```

Check backup status:
```bash
docker-compose --profile backup run --rm postgres_backup ls -la /var/lib/postgresql/backups
```

## Security Notes

- Change default passwords in production
- Consider using Docker secrets for sensitive data
- Restrict network access as needed
- Regular security updates for PostgreSQL images

## Troubleshooting

### Recovery Issues

1. Ensure WAL files are available in the archive directory
2. Check recovery.conf syntax
3. Verify backup integrity
4. Check PostgreSQL logs for errors

### Backup Issues

1. Ensure sufficient disk space
2. Check archive_command permissions
3. Verify network connectivity between services
4. Check backup script permissions
