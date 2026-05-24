#!/usr/bin/env bash
# Create S3 buckets that match the production naming pattern (with -local suffix).
# Runs once on LocalStack startup via /etc/localstack/init/ready.d/.
set -euo pipefail

APP_NAME="${APP_NAME:-plx}"

BUCKETS=(
  ${APP_NAME}-uploads-local
  ${APP_NAME}-analysis-local
  ${APP_NAME}-format-local
  ${APP_NAME}-etl-resources-local
  ${APP_NAME}-etl-output-local
  ${APP_NAME}-error-notify-local
  ${APP_NAME}-lambda-artifacts-local
  ${APP_NAME}-public-resources-local
)

for b in "${BUCKETS[@]}"; do
  if awslocal s3api head-bucket --bucket "$b" 2>/dev/null; then
    echo "[localstack-init] bucket exists: $b"
  else
    echo "[localstack-init] creating bucket: $b"
    awslocal s3 mb "s3://$b" --region ap-northeast-1
  fi
done

echo "[localstack-init] buckets ready"
