#!/usr/bin/env bash
# Creates .env with random secrets. Never overwrites an existing .env
set -euo pipefail

if [[ -f .env ]]; then
  echo ".env already exists, leaving it unchanged."
  exit 0
fi

cat > .env <<ENV
S3_ACCESS_KEY_ID=airflow
S3_SECRET_ACCESS_KEY=$(openssl rand -hex 20)
ENV

chmod 600 .env
echo "Created .env with new random secrets."
