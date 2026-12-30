#!/usr/bin/env bash
# Creates the Secret with the Cloudflare token from .env
set -euo pipefail
cd "$(dirname "$0")/.."

TOKEN=$(grep '^CLOUDFLARE_API_TOKEN=' .env | cut -d= -f2-) || {
  echo "CLOUDFLARE_API_TOKEN is missing in .env" >&2
  exit 1
}

printf '%s' "$TOKEN" |
  kubectl create secret generic cloudflare-api-token \
    --namespace cert-manager \
    --from-file=api-token=/dev/stdin \
    --dry-run=client -o yaml |
  kubectl apply -f -
