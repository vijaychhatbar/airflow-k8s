#!/usr/bin/env bash
# Creates or updates the Kubernetes Secrets from .env. Safe to run multiple times.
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

# Create a Secret, or update it if it already exists
apply_secret() {
  kubectl create secret generic "$@" --dry-run=client -o yaml | kubectl apply -f -
}

# Login that SeaweedFS accepts
apply_secret seaweedfs-s3 -n "$NAMESPACE" \
  --from-literal=AWS_ACCESS_KEY_ID="$S3_ACCESS_KEY_ID" \
  --from-literal=AWS_SECRET_ACCESS_KEY="$S3_SECRET_ACCESS_KEY"

# Airflow connection "s3_logs" for remote logging
CONN_JSON=$(printf '{"conn_type": "aws", "login": "%s", "password": "%s", "extra": {"endpoint_url": "http://seaweedfs:8333", "region_name": "us-east-1"}}' \
  "$S3_ACCESS_KEY_ID" "$S3_SECRET_ACCESS_KEY")

apply_secret airflow-s3-logs-conn -n "$NAMESPACE" \
  --from-literal=AIRFLOW_CONN_S3_LOGS="$CONN_JSON"
