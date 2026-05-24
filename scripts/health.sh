#!/usr/bin/env bash

chk() {
  printf "  %-22s" "$1"
  curl -s -o /dev/null -w "HTTP %{http_code}\n" "$2" 2>/dev/null || echo "no response"
}

chk "backend-api  :5000" "http://localhost:5000/"
chk "admin-api    :8000" "http://localhost:8000/docs"
chk "ai-bom       :8002" "http://localhost:8002/healthz"
chk "etl-service  :8003" "http://localhost:8003/healthz"
chk "ai-fmt       :8004" "http://localhost:8004/healthz"
chk "localstack   :4566" "http://localhost:4566/_localstack/health"
echo
