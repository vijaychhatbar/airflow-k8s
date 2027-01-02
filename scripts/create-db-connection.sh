#!/usr/bin/env bash
# Copies the address and password that the operator made for the database into
# a Secret with the key name that the Airflow chart expects
set -euo pipefail

NAMESPACE="${1:?usage: create-db-connection.sh <namespace>}"

CONNECTION=$(kubectl get secret airflow-db-app -n "$NAMESPACE" -o jsonpath='{.data.uri}' | base64 -d)
[[ -n "$CONNECTION" ]] || { echo "No address in the Secret airflow-db-app" >&2; exit 1; }

kubectl create secret generic airflow-db-connection -n "$NAMESPACE" \
  --from-literal=connection="$CONNECTION" --dry-run=client -o yaml | kubectl apply -f -
