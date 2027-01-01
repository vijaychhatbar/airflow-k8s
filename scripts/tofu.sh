#!/usr/bin/env bash
# Runs OpenTofu with the values from .env. For example: ./scripts/tofu.sh plan
set -euo pipefail
cd "$(dirname "$0")/.."

value() {
  grep "^$1=" .env | cut -d= -f2- || { echo "$1 is missing in .env" >&2; exit 1; }
}

CLOUDFLARE_API_TOKEN=$(value CLOUDFLARE_R2_ADMIN_TOKEN)
TF_VAR_account_id=$(value CLOUDFLARE_ACCOUNT_ID)
export CLOUDFLARE_API_TOKEN TF_VAR_account_id

exec tofu -chdir=terraform "$@"
