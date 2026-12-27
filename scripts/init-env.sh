#!/usr/bin/env bash
# Adds any missing secret to .env with a random value.
# Existing values are never changed.
set -euo pipefail

cd "$(dirname "$0")/.."
touch .env
chmod 600 .env

# add_if_missing NAME VALUE: appends NAME=VALUE unless NAME is already in .env
add_if_missing() {
  if grep -q "^$1=" .env; then
    echo "  $1 already set"
  else
    echo "$1=$2" >> .env
    echo "  $1 added"
  fi
}

echo "Checking .env:"
add_if_missing S3_ACCESS_KEY_ID       "airflow"
add_if_missing S3_SECRET_ACCESS_KEY   "$(openssl rand -hex 20)"
add_if_missing AIRFLOW_FERNET_KEY     "$(openssl rand -base64 32 | tr '+/' '-_')"
add_if_missing AIRFLOW_API_SECRET_KEY "$(openssl rand -hex 16)"
add_if_missing AIRFLOW_JWT_SECRET     "$(openssl rand -hex 64)"
add_if_missing AIRFLOW_ADMIN_EMAIL    "admin@example.com"
add_if_missing AIRFLOW_ADMIN_PASSWORD "$(openssl rand -hex 16)"
add_if_missing GRAFANA_ADMIN_PASSWORD "$(openssl rand -hex 16)"
