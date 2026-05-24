#!/usr/bin/env bash
# Wire {APP_NAME}-analysis-local S3 ObjectCreated events to an SQS queue
# (event-dispatcher then drains that queue and calls ETL over HTTP).
#
# This replaces the production flow:
#     S3 {APP_NAME}-analysis-{env}  ->  EventBridge rule  ->  ECS ETL task
# with:
#     S3 {APP_NAME}-analysis-local  ->  SQS queue         ->  event-dispatcher  ->  ETL HTTP
set -euo pipefail

APP_NAME="${APP_NAME:-plx}"
QUEUE_NAME="${APP_NAME}-s3-analysis-events-local"
BUCKET_NAME="${APP_NAME}-analysis-local"
REGION="ap-northeast-1"
ACCOUNT_ID="000000000000"

QUEUE_URL=$(awslocal sqs create-queue --queue-name "$QUEUE_NAME" --query QueueUrl --output text)
QUEUE_ARN="arn:aws:sqs:${REGION}:${ACCOUNT_ID}:${QUEUE_NAME}"

echo "[localstack-init] SQS queue: $QUEUE_URL"

# Allow S3 to publish into the queue. AWS CLI's --attributes flag expects
# shorthand Key=Value; for complex JSON values we go via a file to avoid
# shell-escaping pitfalls.
POLICY_FILE=$(mktemp)
cat > "$POLICY_FILE" <<EOF
{
  "Policy": "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Principal\":{\"Service\":\"s3.amazonaws.com\"},\"Action\":\"sqs:SendMessage\",\"Resource\":\"${QUEUE_ARN}\",\"Condition\":{\"ArnLike\":{\"aws:SourceArn\":\"arn:aws:s3:::${BUCKET_NAME}\"}}}]}"
}
EOF
awslocal sqs set-queue-attributes \
  --queue-url "$QUEUE_URL" \
  --attributes "file://${POLICY_FILE}"
rm -f "$POLICY_FILE"

# Attach notification config to the analysis bucket — same file-based trick.
NOTIF_FILE=$(mktemp)
cat > "$NOTIF_FILE" <<EOF
{
  "QueueConfigurations": [{
    "Id": "analysis-objectcreated-to-sqs",
    "QueueArn": "${QUEUE_ARN}",
    "Events": ["s3:ObjectCreated:*"]
  }]
}
EOF
awslocal s3api put-bucket-notification-configuration \
  --bucket "$BUCKET_NAME" \
  --notification-configuration "file://${NOTIF_FILE}"
rm -f "$NOTIF_FILE"

echo "[localstack-init] S3 -> SQS notification wired on $BUCKET_NAME"
