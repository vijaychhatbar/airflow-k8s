#!/usr/bin/env bash
# Copies what task pods need from the Airflow namespace to the task namespace.
set -euo pipefail

FROM="${1:?usage: sync-task-config.sh <airflow-namespace> <task-namespace>}"
TO="${2:?usage: sync-task-config.sh <airflow-namespace> <task-namespace>}"

# copy KIND NAME [KEY_TO_LEAVE_OUT]
copy() {
  kubectl get "$1" "$2" -n "$FROM" -o json | python3 -c '
import json, sys
obj = json.load(sys.stdin)
skip = sys.argv[1:]
print(json.dumps({
    "apiVersion": "v1",
    "kind": obj["kind"],
    "metadata": {"name": obj["metadata"]["name"]},
    "data": {k: v for k, v in obj["data"].items() if k not in skip},
}))' "${@:3}" | kubectl apply -n "$TO" -f -
}

copy configmap airflow-config
copy secret airflow-db-connection
copy secret airflow-s3-logs-conn
copy secret airflow-keys jwt-secret
copy secret airflow-slack-conn
