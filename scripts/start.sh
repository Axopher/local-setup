#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"

MODE=${1:-full}

case "$MODE" in
  ai)   profiles=(--profile aws --profile ai) ;;
  db)   profiles=(--profile db) ;;
  api)  profiles=(--profile aws --profile db --profile api) ;;
  etl)  profiles=(--profile aws --profile db --profile etl) ;;
  full) profiles=(--profile aws --profile db --profile ai --profile etl --profile api) ;;
  *)    echo "Unknown mode: $MODE  (ai|db|api|etl|full)"; exit 1 ;;
esac

python3 "$REPO_ROOT/scripts/build_stack.py"
"${COMPOSE[@]}" "${profiles[@]}" up -d --build
