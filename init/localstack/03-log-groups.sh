#!/usr/bin/env bash
# Pre-create CloudWatch log groups so admin-api's log-query path doesn't error.
set -euo pipefail

GROUPS=(
  /aws/lambda/plg-api-local
  /aws/lambda/plg-analysis-local
  /aws/lambda/plg-admin-api-local
  /aws/lambda/plg-etl-local
  /aws/lambda/plg-error-notify-local
  /ecs/plg-etl-task-local
)
for g in "${GROUPS[@]}"; do
  awslocal logs create-log-group --log-group-name "$g" 2>/dev/null || true
done
echo "[localstack-init] log groups ready"
