#!/bin/sh
# Copies the database, encrypts the copy and uploads it. Any error stops the script
set -eu

NAME="airflow-$(date -u +%Y-%m-%d_%H%M%S).dump.age"
cd "$(mktemp -d)"

echo "1. Copy the database"
pg_dump --format=custom --file=db.dump

echo "2. Check that the copy is readable"
pg_restore --file=/dev/null db.dump

echo "3. Encrypt it"
age -r "$BACKUP_PUBLIC_KEY" -o "$NAME" db.dump

echo "4. Upload it"
rclone copyto "$NAME" "r2:$BUCKET/$NAME"

echo "Saved: $NAME ($(du -h "$NAME" | cut -f1))"
