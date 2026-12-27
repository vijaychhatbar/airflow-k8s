#!/usr/bin/env bash
# Creates the Secret with the Slack webhook from .env
set -euo pipefail
cd "$(dirname "$0")/.."

NAMESPACE="${1:-monitoring}"

SLACK_URL=$(grep '^SLACK_WEBHOOK_URL=' .env | cut -d= -f2-) || {
  echo "SLACK_WEBHOOK_URL is missing in .env" >&2
  exit 1
}

kubectl get namespace "$NAMESPACE" >/dev/null 2>&1 || kubectl create namespace "$NAMESPACE"

printf '%s' "$SLACK_URL" |
  kubectl create secret generic slack-webhook \
    --namespace "$NAMESPACE" \
    --from-file=url=/dev/stdin \
    --dry-run=client -o yaml |
  kubectl apply -f -

# Login for Grafana
GRAFANA_PASSWORD=$(grep '^GRAFANA_ADMIN_PASSWORD=' .env | cut -d= -f2-) || {
  echo "GRAFANA_ADMIN_PASSWORD is missing in .env. Run: task env:init" >&2
  exit 1
}

kubectl create secret generic grafana-admin \
  --namespace "$NAMESPACE" \
  --from-literal=admin-user=admin \
  --from-literal=admin-password="$GRAFANA_PASSWORD" \
  --dry-run=client -o yaml |
  kubectl apply -f -

# Login for Loki, so it can store logs in SeaweedFS
S3_KEY=$(grep '^S3_ACCESS_KEY_ID=' .env | cut -d= -f2-)
S3_SECRET=$(grep '^S3_SECRET_ACCESS_KEY=' .env | cut -d= -f2-)

kubectl create secret generic loki-s3 \
  --namespace "$NAMESPACE" \
  --from-literal=AWS_ACCESS_KEY_ID="$S3_KEY" \
  --from-literal=AWS_SECRET_ACCESS_KEY="$S3_SECRET" \
  --dry-run=client -o yaml |
  kubectl apply -f -
