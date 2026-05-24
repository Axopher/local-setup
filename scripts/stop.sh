#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"

if [ "${1:-}" = "nuke" ]; then
  "${COMPOSE[@]}" "${ALL_PROFILES[@]}" down -v
  rm -rf "$REPO_ROOT/init/.runtime"
else
  "${COMPOSE[@]}" "${ALL_PROFILES[@]}" down
fi
