"""
Local replacement for the EventBridge rule that triggers the ETL ECS task
on S3 ObjectCreated events in {APP_NAME}-analysis-*.

Polls a LocalStack SQS queue that S3 notifications are delivered to, then
POSTs to the ETL service's /batch-invoke endpoint — same end behavior as
production, just without EventBridge + ECS in the loop.
"""
from __future__ import annotations

import json
import logging
import os
import time
import urllib.parse

import boto3
import requests

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
log = logging.getLogger("event-dispatcher")

QUEUE_NAME = os.environ["SQS_QUEUE_NAME"]
ETL_URL = os.environ["ETL_BATCH_URL"]
POLL_INTERVAL = float(os.environ.get("POLL_INTERVAL_SECONDS", "2"))

sqs = boto3.client("sqs")  # AWS_ENDPOINT_URL env var routes this to LocalStack


def queue_url() -> str:
    # LocalStack's init scripts may finish a beat after the 's3 ls' healthcheck
    # passes; retry briefly until the queue shows up.
    for attempt in range(30):
        try:
            return sqs.get_queue_url(QueueName=QUEUE_NAME)["QueueUrl"]
        except sqs.exceptions.QueueDoesNotExist:
            log.info("queue %s not ready yet (attempt %d)", QUEUE_NAME, attempt + 1)
            time.sleep(2)
    raise RuntimeError(f"queue {QUEUE_NAME} did not appear in time")


def handle_message(body: str) -> None:
    """S3 notification body -> ETL batch invoke (one per S3 record)."""
    payload = json.loads(body)
    for record in payload.get("Records", []):
        bucket = record["s3"]["bucket"]["name"]
        key = urllib.parse.unquote_plus(record["s3"]["object"]["key"])
        log.info("S3 event bucket=%s key=%s -> ETL", bucket, key)
        try:
            resp = requests.post(ETL_URL, json={"bucket_name": bucket, "object_key": key}, timeout=10)
            resp.raise_for_status()
            log.info("ETL accepted: %s", resp.text)
        except Exception:
            log.exception("ETL invoke failed for s3://%s/%s", bucket, key)


def main() -> None:
    url = queue_url()
    log.info("polling %s every %ss", url, POLL_INTERVAL)
    consecutive_failures = 0
    while True:
        try:
            resp = sqs.receive_message(
                QueueUrl=url,
                MaxNumberOfMessages=10,
                WaitTimeSeconds=int(POLL_INTERVAL),
                VisibilityTimeout=60,
            )
            consecutive_failures = 0
        except Exception:
            consecutive_failures += 1
            log.exception("receive_message failed (%d in a row); retrying", consecutive_failures)
            # WSL/Docker DNS can wedge after laptop sleep — bail so Docker's
            # restart policy recreates the network namespace.
            if consecutive_failures >= 10:
                log.error("too many failures; exiting so Docker restarts us")
                raise SystemExit(1)
            time.sleep(POLL_INTERVAL)
            continue

        for msg in resp.get("Messages", []):
            try:
                handle_message(msg["Body"])
                sqs.delete_message(QueueUrl=url, ReceiptHandle=msg["ReceiptHandle"])
            except Exception:
                log.exception("message handler failed (will retry after visibility)")


if __name__ == "__main__":
    main()
