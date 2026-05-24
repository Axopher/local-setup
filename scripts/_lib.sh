#!/usr/bin/env bash
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

COMPOSE=(docker compose
  --project-directory "$REPO_ROOT"
  --env-file "$REPO_ROOT/.env"
  -f "$REPO_ROOT/init/.runtime/stack.yaml"
)

ALL_PROFILES=(--profile aws --profile db --profile ai --profile etl --profile api)
