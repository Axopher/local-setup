#!/usr/bin/env bash
# End-to-end smoke test: upload a tiny CSV, run it through ai-bom,
# wait for the SQS->ETL pipeline to complete, then verify a Mongo row exists.
# Exits non-zero on failure so it can be wired into CI.
set -euo pipefail

TRACKING_ID="smoke-$(date +%s)"
CSV_PATH="/tmp/plg-smoke-${TRACKING_ID}.csv"
S3_KEY="local/SMOKE_USER/${TRACKING_ID}.csv"

cleanup() { rm -f "$CSV_PATH"; }
trap cleanup EXIT

# ANSI colors — skipped when not a TTY (e.g. CI)
if [ -t 1 ]; then
  G='\033[32m'; R='\033[31m'; Y='\033[33m'; N='\033[0m'
else
  G=''; R=''; Y=''; N=''
fi
ok()   { printf "${G}✓${N} %s\n" "$*"; }
warn() { printf "${Y}!${N} %s\n" "$*"; }
fail() { printf "${R}✗${N} %s\n" "$*"; exit 1; }

echo "── PLG smoke test ──"
echo "tracking_id = $TRACKING_ID"
echo

# ── build a fake iCAD CSV ──────────────────────────────────────────────────────
cat > "$CSV_PATH" <<'EOF'
partNumber,quantity,description,material,supplier
M3X10,5,Bolt,Steel,Misumi
M4X20,2,Screw,Steel,Misumi
SHCS-M5-15,8,Socket head cap screw,Stainless,Misumi
EOF

# ── 1. verify all containers are running ──────────────────────────────────────
echo "[1/5] Verifying containers are up..."
for c in plg-backend-api plg-ai-bom plg-etl plg-event-dispatcher plg-localstack plg-mongo; do
  if ! docker ps --format '{{.Names}}' | grep -q "^${c}$"; then
    fail "container $c is not running — run 'make setup' first"
  fi
done
ok "all containers running"

# ── 2. upload the CSV into LocalStack S3 ──────────────────────────────────────
echo "[2/5] Uploading CSV to LocalStack S3..."
docker cp "$CSV_PATH" plg-localstack:/tmp/smoke.csv >/dev/null
docker exec plg-localstack awslocal s3 cp /tmp/smoke.csv "s3://plg-uploads-local/${S3_KEY}" >/dev/null
ok "s3://plg-uploads-local/${S3_KEY}"

# ── 3. invoke ai-bom directly ─────────────────────────────────────────────────
echo "[3/5] Invoking ai-bom..."
PAYLOAD=$(cat <<EOF
{
  "stage": "local",
  "bucket_name": "plg-uploads-local",
  "object_key": "${S3_KEY}",
  "file_name": "${TRACKING_ID}.csv",
  "customer_code": "SMOKE",
  "user_code": "USER",
  "tracking_id": "${TRACKING_ID}",
  "user_data_type": 1
}
EOF
)
RESP=$(curl -sS -X POST http://localhost:8002/lambda-invoke \
  -H 'content-type: application/json' \
  --data "$PAYLOAD")
echo "  ai-bom response: $RESP"
ok "ai-bom accepted the invocation"

# ── 4. wait for analysis JSON in S3 ───────────────────────────────────────────
echo "[4/5] Waiting up to 120s for analysis output in plg-analysis-local..."
found=0
for i in $(seq 1 60); do
  if docker exec plg-localstack awslocal s3 ls "s3://plg-analysis-local/" --recursive 2>/dev/null | grep -q "$TRACKING_ID"; then
    ok "analysis JSON present in plg-analysis-local"
    found=1
    break
  fi
  sleep 2
done
if [ "$found" -eq 0 ]; then
  warn "analysis output not found after 120s — diagnosing ai-bom..."
  echo ""

  AIBOM_LOGS=$(docker logs plg-ai-bom --tail=40 2>&1)

  if echo "$AIBOM_LOGS" | grep -qiE "401|unauthorized|api.?key|subscription.?key|invalid.*key|key.*invalid"; then
    warn "Azure OpenAI authentication failure detected."
    warn "  Fix: set AZURE_OPENAI_APIM_ENDPOINT and AZURE_OCP_APIM_SUBSCRIPTION_KEY in .env"
    warn "  Then: make restart"
  elif echo "$AIBOM_LOGS" | grep -qiE "ssl|certificate|cert|CatoNetwork|CERTIFICATE_VERIFY_FAILED"; then
    warn "SSL / CA certificate error detected."
    warn "  Fix: check CA_CERT_PATH in .env points to the Cato Networks cert file"
    warn "  Then: make restart"
  elif echo "$AIBOM_LOGS" | grep -qiE "connection.*refused|timeout|name.*resolution|nodename"; then
    warn "Network error detected (DNS / connection refused)."
    warn "  Fix: make sure localstack is healthy → make health"
  elif echo "$AIBOM_LOGS" | grep -qiE "error|exception|traceback" ; then
    warn "ai-bom logged an error. Last 20 lines:"
    echo "$AIBOM_LOGS" | tail -20 | sed 's/^/    /'
  else
    warn "No obvious error pattern found. Last 20 lines of ai-bom:"
    echo "$AIBOM_LOGS" | tail -20 | sed 's/^/    /'
  fi

  echo ""
  warn "Full logs: make logs svc=ai-bom"
  exit 1
fi

# ── 5. wait for ETL row in Mongo ──────────────────────────────────────────────
echo "[5/5] Waiting up to 60s for ETL row in Mongo..."
COUNT=0
for i in $(seq 1 30); do
  COUNT=$(docker exec plg-mongo mongosh --quiet \
    "mongodb://plg:plgpass@localhost:27017/plg?authSource=admin" \
    --eval "db.processed_boms.countDocuments({trackingId: '${TRACKING_ID}'})" \
    2>/dev/null | tail -1 || echo "0")
  if [[ "$COUNT" =~ ^[1-9] ]]; then
    ok "Mongo processed_boms has $COUNT row(s) for trackingId=$TRACKING_ID"
    break
  fi
  sleep 2
done
if [[ ! "${COUNT:-0}" =~ ^[1-9] ]]; then
  warn "no Mongo row yet — check: make logs svc=etl-service"
  exit 1
fi

echo
ok "Smoke test passed."
