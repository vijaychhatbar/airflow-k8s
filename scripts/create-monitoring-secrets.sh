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
