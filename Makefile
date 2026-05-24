SHELL := /bin/bash

.PHONY: help generate \
        setup up up-ai up-db up-api up-etl \
        down nuke restart \
        logs ps health smoke \
        shell-be shell-ai shell-etl shell-admin mongo-shell \
        awslocal buckets-ls

help:
	@awk 'BEGIN{FS=":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-16s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup: ## First-time setup: generate stack and start all services
	@./scripts/start.sh full
	@echo ""
	@echo "  Stack is up. What to do next:"
	@echo "    make health     check all service endpoints"
	@echo "    make smoke      run the end-to-end pipeline test"
	@echo "    make logs       tail live logs"

up: ## Start full stack
	@./scripts/start.sh full

up-ai: ## Start AWS + AI services only
	@./scripts/start.sh ai

up-db: ## Start database only
	@./scripts/start.sh db

up-api: ## Start AWS + DB + API services
	@./scripts/start.sh api

up-etl: ## Start AWS + DB + ETL services
	@./scripts/start.sh etl

down: ## Stop all services
	@./scripts/stop.sh

nuke: ## Stop all services and wipe volumes
	@./scripts/stop.sh nuke

restart: ## Regenerate stack and restart all services
	@./scripts/start.sh full

logs: ## Tail logs  (svc=<name> for a single service)
	@./scripts/logs.sh $(svc)

ps: ## List running containers
	@docker compose --project-directory . --env-file .env \
	  --profile aws --profile db --profile ai --profile etl --profile api \
	  -f init/.runtime/stack.yaml ps

health: ## Check all service health endpoints
	@./scripts/health.sh

smoke: ## Run end-to-end pipeline smoke test
	@./scripts/smoke.sh

shell-be: ## bash into backend-api
	@./scripts/shell.sh be

shell-ai: ## bash into ai-bom
	@./scripts/shell.sh ai

shell-etl: ## bash into etl-service
	@./scripts/shell.sh etl

shell-admin: ## bash into admin-api
	@./scripts/shell.sh admin

mongo-shell: ## Open mongosh in the mongo container
	@./scripts/shell.sh mongo

generate: ## Regenerate stack configuration
	@python3 scripts/build_stack.py

awslocal: ## Run an awslocal command  — usage: make awslocal cmd='s3 ls'
	@[ -n "$(cmd)" ] || { echo "  Usage: make awslocal cmd='s3 ls'"; echo "         make awslocal cmd='sqs list-queues'"; exit 1; }
	@docker exec plg-localstack awslocal $(cmd)

buckets-ls: ## List all S3 buckets in localstack
	@docker exec plg-localstack awslocal s3 ls
