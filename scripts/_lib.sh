#!/usr/bin/env bash
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -f "$REPO_ROOT/.env" ]; then
  set -a
  # shellcheck source=/dev/null
  source "$REPO_ROOT/.env"
  set +a
fi

APP_NAME="${APP_NAME:-plx}"
DB_USER="${DB_USER:-plx}"
DB_PASS="${DB_PASS:-plxpass}"
DB_NAME="${DB_NAME:-plx}"

COMPOSE=(docker compose
  --project-directory "$REPO_ROOT"
  --env-file "$REPO_ROOT/.env"
)

ALL_PROFILES=(--profile aws --profile db --profile ai --profile etl --profile api)
