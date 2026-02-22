#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DATE="$(date +%F)"
BACKUP_DIR="$BASE_DIR/backups/$DATE"

mkdir -p "$BACKUP_DIR"

# PostgreSQL dump
/usr/bin/docker compose -f "$BASE_DIR/docker-compose.yml" exec -T postgres pg_dump -U synapse -d synapse > "$BACKUP_DIR/postgres.sql"

# Synapse data (includes media and keys)
tar -czf "$BACKUP_DIR/synapse-data.tar.gz" -C "$BASE_DIR/data" synapse

# Configs
tar -czf "$BACKUP_DIR/configs.tar.gz" -C "$BASE_DIR/config" .

echo "Backup completed: $BACKUP_DIR"
