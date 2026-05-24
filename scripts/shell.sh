#!/usr/bin/env bash
set -euo pipefail

TARGET=${1:-be}

case "$TARGET" in
  be|backend) container="plg-backend-api" ;;
  ai)         container="plg-ai-bom" ;;
  etl)        container="plg-etl" ;;
  admin)      container="plg-admin-api" ;;
  mongo)      docker exec -it plg-mongo mongosh -u plg -p plgpass --authenticationDatabase admin; exit ;;
  *)          echo "Unknown target: $TARGET  (be|ai|etl|admin|mongo)"; exit 1 ;;
esac

docker exec -it "$container" bash
