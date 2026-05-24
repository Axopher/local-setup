#!/usr/bin/env bash
# Pre-create CloudWatch log groups so admin-api's log-query path doesn't error.
set -euo pipefail

APP_NAME="${APP_NAME:-plx}"

GROUPS=(
  /aws/lambda/${APP_NAME}-api-local
  /aws/lambda/${APP_NAME}-analysis-local
  /aws/lambda/${APP_NAME}-admin-api-local
  /aws/lambda/${APP_NAME}-etl-local
  /aws/lambda/${APP_NAME}-error-notify-local
  /ecs/${APP_NAME}-etl-task-local
)
for g in "${GROUPS[@]}"; do
  awslocal logs create-log-group --log-group-name "$g" 2>/dev/null || true
done
echo "[localstack-init] log groups ready"
