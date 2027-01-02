#!/usr/bin/env bash
# Proves that the newest backup works. It restores it into a separate practice
# database, compares the numbers and removes it again. Run with: task backup:test
set -euo pipefail
cd "$(dirname "$0")/.."

set -a
source .env
set +a

TEST_DB=restore_test
DB_POD=$(kubectl get pod -n airflow -l cnpg.io/cluster=airflow-db,cnpg.io/instanceRole=primary -o name)
IMAGE=$(kubectl get cronjob db-backup -n airflow -o jsonpath='{.spec.jobTemplate.spec.template.spec.containers[0].image}')
export RCLONE_CONFIG_R2_ENDPOINT="https://$CLOUDFLARE_ACCOUNT_ID.eu.r2.cloudflarestorage.com"
export RCLONE_CONFIG_R2_ACCESS_KEY_ID=$R2_ACCESS_KEY_ID
export RCLONE_CONFIG_R2_SECRET_ACCESS_KEY=$R2_SECRET_ACCESS_KEY

# Runs a command on this server with the tools from our backup image
tools() {
  docker run --rm -e BACKUP_PRIVATE_KEY -e RCLONE_CONFIG_R2_ENDPOINT \
    -e RCLONE_CONFIG_R2_ACCESS_KEY_ID -e RCLONE_CONFIG_R2_SECRET_ACCESS_KEY \
    --entrypoint sh "$IMAGE" -c "set -o pipefail; $1"
}

# Runs a command in the pod of the database
db() {
  kubectl exec -i -n airflow "$DB_POD" -c postgres -- bash -c "$1"
}

count() {
  db "psql -At -d $1" <<'SQL'
SELECT 'runs',  count(*) FROM dag_run
UNION ALL SELECT 'tasks', count(*) FROM task_instance
UNION ALL SELECT 'users', count(*) FROM ab_user
ORDER BY 1;
SQL
}

NEWEST=$(tools 'rclone lsf r2:airflow-backups | sort | tail -n 1')
[[ -n "$NEWEST" ]] || { echo "No backup found" >&2; exit 1; }
echo "Newest backup: $NEWEST"

# Always remove the practice database. Also after an error
trap 'db "dropdb --if-exists $TEST_DB" </dev/null' EXIT
db "dropdb --if-exists $TEST_DB && createdb $TEST_DB" </dev/null

echo "Download, decrypt and restore it"
tools "echo \"\$BACKUP_PRIVATE_KEY\" > /tmp/key; rclone cat r2:airflow-backups/$NEWEST | age -d -i /tmp/key" |
  db "pg_restore --no-owner --exit-on-error -d $TEST_DB"

echo "--- In backup"
count "$TEST_DB"
echo "--- In real database"
count airflow
