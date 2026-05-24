#!/usr/bin/env bash
# Create S3 buckets that match the production naming pattern (with -local suffix).
# Runs once on LocalStack startup via /etc/localstack/init/ready.d/.
set -euo pipefail

BUCKETS=(
  plg-uploads-local
  plg-analysis-local
  plg-format-local
  plg-etl-resources-local
  plg-etl-output-local
  plg-error-notify-local
  plg-lambda-artifacts-local
  plg-public-resources-local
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
