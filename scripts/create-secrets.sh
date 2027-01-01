#!/usr/bin/env bash
# Creates or updates the Kubernetes Secrets from .env. Safe to run again.
set -euo pipefail

NAMESPACE="${1:?usage: create-secrets.sh <namespace>}"

# Always work from the repo root, wherever the script is started from
cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  echo "Missing .env. Run: task env:init" >&2
  exit 1
fi

# Load .env and export every variable in it
set -a
source .env
set +a

: "${S3_ACCESS_KEY_ID:?missing in .env}"
: "${S3_SECRET_ACCESS_KEY:?missing in .env}"
: "${AIRFLOW_FERNET_KEY:?missing in .env}"
: "${AIRFLOW_API_SECRET_KEY:?missing in .env}"
: "${AIRFLOW_JWT_SECRET:?missing in .env}"

# Create a Secret, or update it if it already exists
apply_secret() {
  kubectl create secret generic "$@" --dry-run=client -o yaml | kubectl apply -f -
}

# Login that SeaweedFS accepts
apply_secret seaweedfs-s3 -n "$NAMESPACE" \
  --from-literal=AWS_ACCESS_KEY_ID="$S3_ACCESS_KEY_ID" \
  --from-literal=AWS_SECRET_ACCESS_KEY="$S3_SECRET_ACCESS_KEY"

# Airflow connection "s3_logs" for remote logging
CONN_JSON=$(printf '{"conn_type": "aws", "login": "%s", "password": "%s", "extra": {"endpoint_url": "http://seaweedfs.airflow:8333", "region_name": "us-east-1"}}' \
  "$S3_ACCESS_KEY_ID" "$S3_SECRET_ACCESS_KEY")

apply_secret airflow-s3-logs-conn -n "$NAMESPACE" \
  --from-literal=AIRFLOW_CONN_S3_LOGS="$CONN_JSON"

# Static Airflow keys - key names are the ones the Airflow chart expects
apply_secret airflow-keys -n "$NAMESPACE" \
  --from-literal=fernet-key="$AIRFLOW_FERNET_KEY" \
  --from-literal=api-secret-key="$AIRFLOW_API_SECRET_KEY" \
  --from-literal=jwt-secret="$AIRFLOW_JWT_SECRET"

# Airflow connection "slack_alerts" for messages about failed tasks
: "${SLACK_WEBHOOK_URL:?missing in .env}"
apply_secret airflow-slack-conn -n "$NAMESPACE" \
  --from-literal=AIRFLOW_CONN_SLACK_ALERTS="{\"conn_type\": \"slackwebhook\", \"password\": \"$SLACK_WEBHOOK_URL\"}"
# Password of the Airflow user "admin"
: "${AIRFLOW_ADMIN_PASSWORD:?missing in .env}"
apply_secret airflow-admin -n "$NAMESPACE" \
  --from-literal=password="$AIRFLOW_ADMIN_PASSWORD" \
  --from-literal=email="${AIRFLOW_ADMIN_EMAIL:?missing in .env}"

# Nightly backup: storage at Cloudflare and the key that encrypts.
# The names are the ones rclone and our script expect
apply_secret db-backup -n "$NAMESPACE" \
  --from-literal=RCLONE_CONFIG_R2_ENDPOINT="https://${CLOUDFLARE_ACCOUNT_ID:?missing in .env}.eu.r2.cloudflarestorage.com" \
  --from-literal=RCLONE_CONFIG_R2_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID:?missing in .env}" \
  --from-literal=RCLONE_CONFIG_R2_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY:?missing in .env}" \
  --from-literal=BACKUP_PUBLIC_KEY="${BACKUP_PUBLIC_KEY:?missing in .env}"
