#!/bin/bash
set -e

DB_PATH=${ZEITERFASSUNG_DB:-/data/zeiterfassung.db}
BACKUP_PATH=${BACKUPS_DIR:-/data/backups}

mkdir -p "$BACKUP_PATH"

if [ ! -f "$DB_PATH" ]; then
    echo "=== Initialisiere neue Datenbank ==="
    python3 init_db.py
    echo "=== Datenbank erstellt ==="
fi

VERSION=$(grep APP_VERSION app.py | cut -d'"' -f2 2>/dev/null || echo "unbekannt")
echo "=== Starte Zeiterfassung $VERSION ==="

exec gunicorn \
    --bind 0.0.0.0:5000 \
    --workers 2 \
    --timeout 120 \
    --access-logfile - \
    app:app
