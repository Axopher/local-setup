#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"

SVC=${1:-}

if [ -n "$SVC" ]; then
  "${COMPOSE[@]}" "${ALL_PROFILES[@]}" logs -f --tail=100 "$SVC"
else
  "${COMPOSE[@]}" "${ALL_PROFILES[@]}" logs -f --tail=500 backend-api ai-bom event-dispatcher etl-service
fi
