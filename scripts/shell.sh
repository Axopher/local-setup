#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"

TARGET=${1:-be}

case "$TARGET" in
  be|backend) container="${APP_NAME}-backend-api" ;;
  ai)         container="${APP_NAME}-ai-bom" ;;
  etl)        container="${APP_NAME}-etl" ;;
  admin)      container="${APP_NAME}-admin-api" ;;
  mongo)      docker exec -it "${APP_NAME}-mongo" mongosh -u "$DB_USER" -p "$DB_PASS" --authenticationDatabase admin; exit ;;
  *)          echo "Unknown target: $TARGET  (be|ai|etl|admin|mongo)"; exit 1 ;;
esac

docker exec -it "$container" bash
