# pro_manage developer entry points. `make help` lists them.
SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

COMPOSE_DIR := deploy/compose
COMPOSE     := docker compose --env-file $(COMPOSE_DIR)/.env -f $(COMPOSE_DIR)/docker-compose.dev.yml
COMPOSE_CI  := docker compose --env-file $(COMPOSE_DIR)/.env.ci -f $(COMPOSE_DIR)/docker-compose.dev.yml --profile stub
MDEMG       := docker compose --env-file $(COMPOSE_DIR)/.env -f $(COMPOSE_DIR)/docker-compose.mdemg.yml
GO_DIR      := services/pm-core
IDPI_DIR    := connectors/idpi/oidc
SIGI_DIR    := connectors/sigi/stub
COMMSI_DIR  := connectors/commsi/smtp
ERPI_DIR    := connectors/erpi/stub
GO_MODULES  := $(GO_DIR) $(IDPI_DIR) $(SIGI_DIR) $(COMMSI_DIR) $(ERPI_DIR)
PY_DIR      := services/pm-sidecar
FE_DIR      := apps/pm-frontend
VERSION     ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)
GIT_SHA     ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo unknown)
export UDTS_TARGET ?= 127.0.0.1:8090
export UDTS_IDPI_TARGET ?= 127.0.0.1:7080
export UDTS_SIGI_TARGET ?= 127.0.0.1:7090
export UDTS_COMMSI_TARGET ?= 127.0.0.1:7100
export UDTS_ERPI_TARGET ?= 127.0.0.1:7110

UXTS_PY     := uv run -q --no-project --with requests --with jsonpath-ng python
UATS_RUNNER := $(UXTS_PY) docs/tests/uats/runners/uats_runner.py
# Service URLs the UATS specs default to; override to point at another stack.
export PM_CORE_URL     ?= http://127.0.0.1:8080
export PM_WORKERS_URL  ?= http://127.0.0.1:8081
export PM_SIDECAR_URL  ?= http://127.0.0.1:7070
export PM_FRONTEND_URL ?= http://127.0.0.1:3100
export STUB_MDEMG_URL  ?= http://127.0.0.1:9997

.PHONY: help env dev dev-stub dev-down dev-logs mdemg-up mdemg-down mdemg-logs db-seed db-psql sqlc go-test-integration \
        build test lint smoke smoke-stub ci-local hooks tutorial tutorial-serve \
        go-build go-test go-lint py-sync py-test py-lint fe-install fe-typecheck fe-build \
        proto proto-lint proto-breaking \
        uxts test-uats test-udts test-idpi-live test-uats-stub test-uats-live test-mdemg-stub test-mdemg-live check-outbox test-outbox-stub check-car test-car-stub check-login check-screens test-usts test-uxts-hashes uxts-add-hashes \
        test-unts unts-update verify-inventories check-matrix

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

env: ## Create deploy/compose/.env from the example (never overwrites)
	@test -f $(COMPOSE_DIR)/.env || { cp $(COMPOSE_DIR)/.env.example $(COMPOSE_DIR)/.env; \
	  sed -i '' "s/^MDEMG_API_KEY=$$/MDEMG_API_KEY=$$(openssl rand -hex 24)/" $(COMPOSE_DIR)/.env; \
	  sed -i '' "s/^MDEMG_J17_TICKET_SECRET=$$/MDEMG_J17_TICKET_SECRET=$$(openssl rand -hex 32)/" $(COMPOSE_DIR)/.env; \
	  sed -i '' "s/^AUDIT_CHAIN_KEY=$$/AUDIT_CHAIN_KEY=$$(openssl rand -hex 32)/" $(COMPOSE_DIR)/.env; \
	  echo "wrote $(COMPOSE_DIR)/.env (edit the change-me-dev passwords if you like)"; }

# ---------------------------------------------------------------- dev stacks

dev: env ## Bring up the dev stack against the dedicated MDEMG stack (make mdemg-up first)
	$(COMPOSE) up -d --build
	@$(MAKE) --no-print-directory smoke

dev-stub: env ## Bring up the dev stack with the stub MDEMG (what PR CI runs)
	MDEMG_BASE_URL=http://stub-mdemg:9999 $(COMPOSE) --profile stub up -d --build
	@$(MAKE) --no-print-directory smoke-stub

dev-down: ## Stop the dev stack (keeps volumes; add V=1 to drop them)
	$(COMPOSE) --profile stub down $(if $(V),-v,)

dev-logs: ## Tail dev stack logs
	$(COMPOSE) --profile stub logs -f --tail=100

mdemg-up: env ## Bring up pro_manage's dedicated MDEMG stack (pinned v0.11.0-beta.3)
	$(MDEMG) up -d
	@echo "MDEMG at http://127.0.0.1:$${PM_MDEMG_PORT:-9998} (X-API-Key from $(COMPOSE_DIR)/.env)"

mdemg-down: ## Stop the dedicated MDEMG stack (keeps volumes; V=1 drops them)
	$(MDEMG) down $(if $(V),-v,)

mdemg-logs: ## Tail the dedicated MDEMG stack logs
	$(MDEMG) logs -f --tail=100

smoke: ## Probe every service in the running dev stack
	@set -a; source $(COMPOSE_DIR)/.env; set +a; scripts/smoke.sh

smoke-stub: ## Probe every service including the stub MDEMG
	@set -a; source $(COMPOSE_DIR)/.env; set +a; scripts/smoke.sh --stub

# ---------------------------------------------------------------- database

db-seed: ## Load the Northfield Spirits Co. dev seed into the running dev stack (idempotent)
	$(COMPOSE) exec -T postgres psql -v ON_ERROR_STOP=1 -U pm -d pm_core < $(GO_DIR)/db/seeds/northfield.sql

db-psql: ## psql into the dev database
	$(COMPOSE) exec postgres psql -U pm -d pm_core

sqlc: ## Regenerate internal/db from db/queries (pinned sqlc via go run)
	cd $(GO_DIR) && go run github.com/sqlc-dev/sqlc/cmd/sqlc@v1.31.1 generate

go-test-integration: ## Go integration tests against TEST_DATABASE_URL (the dev stack's Postgres by default)
	cd $(GO_DIR) && TEST_DATABASE_URL=$${TEST_DATABASE_URL:-postgres://pm:$$(grep ^POSTGRES_PASSWORD= ../../$(COMPOSE_DIR)/.env | cut -d= -f2)@127.0.0.1:$${PM_POSTGRES_PORT:-5440}/pm_core?sslmode=disable} go test -tags integration -count=1 ./internal/store/

# ---------------------------------------------------------------- build/test

build: go-build fe-build ## Build everything that builds locally

test: go-test py-test fe-typecheck ## Run all unit tests and type checks

lint: go-lint py-lint proto-lint ## Run all linters

go-build: ## Build the Go binaries (pm-core module and every connector module)
	cd $(GO_DIR) && go build -ldflags "-X github.com/reh3376/pro-manage/services/pm-core/internal/config.Version=$(VERSION) -X github.com/reh3376/pro-manage/services/pm-core/internal/config.GitSHA=$(GIT_SHA)" ./...
	cd $(IDPI_DIR) && go build ./...
	cd $(SIGI_DIR) && go build ./...
	cd $(COMMSI_DIR) && go build ./...
	cd $(ERPI_DIR) && go build ./...

go-test: ## Go unit tests (race detector on) in every Go module
	@set -e; for m in $(GO_MODULES); do echo "== go test: $$m"; (cd $$m && go test -race -count=1 ./...); done

go-lint: ## go vet in every Go module (golangci-lint arrives with the first real service code)
	@set -e; for m in $(GO_MODULES); do echo "== go vet + gofmt: $$m"; (cd $$m && go vet ./... && unformatted=$$(gofmt -l .) && if [ -n "$$unformatted" ]; then echo "gofmt needed: $$unformatted"; exit 1; fi); done

py-sync: ## Install the sidecar environment with uv
	cd $(PY_DIR) && uv sync

py-test: py-sync ## Sidecar unit tests
	cd $(PY_DIR) && uv run pytest -q

py-lint: py-sync ## Sidecar lint and type check
	cd $(PY_DIR) && uv run ruff check . && uv run mypy src

fe-install: ## Install frontend dependencies
	cd $(FE_DIR) && pnpm install --frozen-lockfile

fe-typecheck: fe-install ## Frontend type check
	cd $(FE_DIR) && pnpm typecheck

fe-build: fe-install ## Frontend production build
	cd $(FE_DIR) && pnpm build

tutorial: ## Build the onboarding tutorial (docs/tutorial.md) into build/tutorial-static with tutorial-forge (needs `cd scripts/tutorial-forge && npm ci` once)
	@test -d scripts/tutorial-forge/node_modules || { echo "tutorial-forge deps not installed: cd scripts/tutorial-forge && npm ci"; exit 1; }
	node scripts/tutorial-forge/cli.mjs build --config tutorial.config.json

tutorial-serve: tutorial ## Build the tutorial and serve it on http://127.0.0.1:8765
	cd build/tutorial-static && python3 -m http.server 8765 --bind 127.0.0.1

proto: proto-lint ## Generate Go and Python code from proto/
	cd proto && buf generate

proto-lint: ## Lint protos
	cd proto && buf lint

proto-breaking: ## Check protos for breaking changes against main
	cd proto && buf breaking --against '.git#branch=main,subdir=proto'

ci-local: lint test uxts ## What PR CI runs, minus the compose smoke and live UATS
	@echo "ci-local: ok"

# ---------------------------------------------------------------- UxTS (FSD §12)

uxts: test-uxts-hashes test-unts verify-inventories check-matrix ## Static UxTS gates (what the uxts CI job runs)

test-uats: ## UATS validate-all for the services against the running dev stack (set *_URL to retarget)
	@set -e; for t in pm-core pm-workers pm-sidecar pm-frontend; do \
	  echo "== uats: $$t"; $(UATS_RUNNER) validate-all --spec-dir docs/tests/uats/specs/$$t --base-url $$(python3 -c "import os;print(os.environ['PM_'+'$$t'.upper().replace('PM-','').replace('-','_')+'_URL'])"); done

test-udts: ## UDTS gRPC contract specs against the running dev stack (pm-core, IdPi_OIDC, Sigi_STUB, Commsi_SMTP, ERPi_STUB at UDTS_*_TARGET)
	cd $(GO_DIR) && UDTS_TARGET=$(UDTS_TARGET) go test -count=1 -v ./tests/udts/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+contract_test)"
	cd $(IDPI_DIR) && UDTS_IDPI_TARGET=$(UDTS_IDPI_TARGET) go test -count=1 -v ./tests/udts/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+contract_test)"
	cd $(SIGI_DIR) && UDTS_SIGI_TARGET=$(UDTS_SIGI_TARGET) go test -count=1 -v ./tests/udts/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+contract_test)"
	cd $(COMMSI_DIR) && UDTS_COMMSI_TARGET=$(UDTS_COMMSI_TARGET) go test -count=1 -v ./tests/udts/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+contract_test)"
	cd $(ERPI_DIR) && UDTS_ERPI_TARGET=$(UDTS_ERPI_TARGET) go test -count=1 -v ./tests/udts/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+contract_test)"

test-usts: ## USTS security specs against the running dev stack (needs the seed; USTS_AUTH_ENABLED lets the vendored runner run authentication specs)
	USTS_AUTH_ENABLED=true $(UXTS_PY) docs/tests/usts/runners/usts_runner.py --spec "docs/tests/usts/specs/pm-core/*.usts.json" --base-url $(PM_CORE_URL)

check-login: ## SSO login end to end through pm-core, IdPi_OIDC, and the dev Keycloak (cookie jar drives the login form)
	cd $(GO_DIR) && PM_CORE_URL=$(PM_CORE_URL) go test -tags integration -count=1 -v -run SSOLogin ./tests/login/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+login_test)"

check-screens: ## Persona screens end to end: sign in as LOGIN_USER (default alice.owner) and walk projects, project page, CAR form, approval screen, inbox
	cd $(GO_DIR) && PM_CORE_URL=$(PM_CORE_URL) PM_FRONTEND_URL=$(PM_FRONTEND_URL) LOGIN_USER=$${LOGIN_USER:-alice.owner} go test -tags integration -count=1 -v -run PersonaScreens ./tests/login/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+screens_test)"

test-idpi-live: ## IdPi_OIDC integration test against the dev stack's Keycloak (password grant through pm-dev-cli)
	cd $(IDPI_DIR) && IDPI_TEST_ISSUER=http://127.0.0.1:$${PM_KEYCLOAK_PORT:-8180}/realms/northfield go test -tags integration -count=1 -v ./tests/integration/ 2>&1 | grep -E "^(=== RUN|--- |ok|FAIL|\s+keycloak_test)"

test-mdemg-stub: ## Adapter integration tests against the stub MDEMG in the running stack
	cd $(GO_DIR) && MDEMG_TEST_URL=$(STUB_MDEMG_URL) MDEMG_TEST_KEY=$${MDEMG_API_KEY:-$$(grep ^MDEMG_API_KEY= ../../$(COMPOSE_DIR)/.env | cut -d= -f2)} go test -tags integration -count=1 ./pkg/mdemgadapter/

test-mdemg-live: env ## Adapter integration tests against the dedicated MDEMG stack (workstation only)
	@set -a; source $(COMPOSE_DIR)/.env; set +a; cd $(GO_DIR) && MDEMG_TEST_URL=http://127.0.0.1:$${PM_MDEMG_PORT:-9998} MDEMG_TEST_KEY=$$MDEMG_API_KEY MDEMG_TEST_LIVE=1 go test -tags integration -count=1 -v ./pkg/mdemgadapter/

check-outbox: ## Prove the outbox path end to end in the running dev stack (needs the seed)
	@set -a; source $(COMPOSE_DIR)/.env; set +a; scripts/outbox_check.sh

test-outbox-stub: ## Outbox integration tests against the stack's Postgres and the stub MDEMG
	cd $(GO_DIR) && TEST_DATABASE_URL=$${TEST_DATABASE_URL:-postgres://pm:$$(grep ^POSTGRES_PASSWORD= ../../$(COMPOSE_DIR)/.env | cut -d= -f2)@127.0.0.1:$${PM_POSTGRES_PORT:-5440}/pm_core?sslmode=disable} MDEMG_TEST_URL=$(STUB_MDEMG_URL) MDEMG_TEST_KEY=$${MDEMG_API_KEY:-$$(grep ^MDEMG_API_KEY= ../../$(COMPOSE_DIR)/.env | cut -d= -f2)} go test -tags integration -count=1 ./internal/outbox/

check-car: ## The Phase 0 exit test: toy CAR end to end through the REST edge of the running dev stack (needs the seed)
	@set -a; source $(COMPOSE_DIR)/.env; set +a; scripts/car_check.sh

test-car-stub: ## CAR domain integration tests (chain, tiers, deny, refusal) against the stack's Postgres and the stub MDEMG
	cd $(GO_DIR) && TEST_DATABASE_URL=$${TEST_DATABASE_URL:-postgres://pm:$$(grep ^POSTGRES_PASSWORD= ../../$(COMPOSE_DIR)/.env | cut -d= -f2)@127.0.0.1:$${PM_POSTGRES_PORT:-5440}/pm_core?sslmode=disable} MDEMG_TEST_URL=$(STUB_MDEMG_URL) MDEMG_TEST_KEY=$${MDEMG_API_KEY:-$$(grep ^MDEMG_API_KEY= ../../$(COMPOSE_DIR)/.env | cut -d= -f2)} go test -tags integration -count=1 ./internal/domain/

test-uats-stub: ## UATS validate-all against the stub MDEMG (needs `make dev-stub` or the CI stack)
	MDEMG_API_KEY=$${MDEMG_API_KEY:-$$(grep ^MDEMG_API_KEY= $(COMPOSE_DIR)/.env | cut -d= -f2)} $(UATS_RUNNER) validate-all --spec-dir docs/tests/uats/specs/stub-mdemg --base-url $(STUB_MDEMG_URL)

test-uats-live: env ## UATS validate-all against the dedicated MDEMG stack (workstation only; pre-merge for adapter changes)
	@set -a; source $(COMPOSE_DIR)/.env; set +a; \
	  $(UATS_RUNNER) validate-all --spec-dir docs/tests/uats/specs/mdemg --base-url http://127.0.0.1:$${PM_MDEMG_PORT:-9998} --timeout 90

test-uxts-hashes: ## Verify config.sha256 on every UxTS spec (merge-blocking)
	$(UATS_RUNNER) verify-hashes --spec-dir docs/tests/uats/specs --pattern "**/*.uats.json"

uxts-add-hashes: ## Re-pin config.sha256 after editing specs (commit the result in the same PR)
	$(UATS_RUNNER) add-hashes --spec-dir docs/tests/uats/specs --pattern "**/*.uats.json"
	@$(MAKE) --no-print-directory unts-update

test-unts: ## UNTS: governed artifacts match the registry (merge-blocking)
	python3 scripts/unts.py verify

unts-update: ## UNTS: recompute the registry after a reviewed change
	python3 scripts/unts.py update

verify-inventories: ## Adjudication registries: every declaration has an entry (merge-blocking)
	python3 scripts/verify_inventories.py

check-matrix: ## Framework matrix currency (fails when 30+ days behind the newest spec)
	python3 scripts/check_matrix_currency.py

hooks: ## Install the pre-commit gate (inventories, UNTS, spec hashes, gofmt)
	git config core.hooksPath scripts/hooks
	chmod +x scripts/hooks/*
	@echo "hooks installed (git config core.hooksPath scripts/hooks)"

# >>> repo-tutorial >>>
# Tutorial targets, managed by repo-tutorial (`tutorial.py upgrade` rewrites this block).
.PHONY: sync-tutorial-embed verify-tutorial-embed check-tutorial-build lint-tutorial check-tutorial serve-tutorial tutorial-zip

TUTORIAL_ZIP := $(notdir $(CURDIR))-tutorial.zip

# Render the deck: every Mermaid block to SVG, acronyms expanded on first use, the
# TOC sidebar, one self-contained static site under build/tutorial-static/.
sync-tutorial-embed:
	@test -d scripts/tutorial-forge/node_modules \
		|| (echo "tutorial-forge deps not installed; run: cd scripts/tutorial-forge && npm ci" && exit 1)
	@node scripts/tutorial-forge/cli.mjs build --config tutorial.config.json

# Drift gate: the build's SOURCE_SHA256.txt matches the current sources.
verify-tutorial-embed:
	@python3 scripts/verify_tutorial_embed.py \
		|| (echo ""; echo "DRIFT: run 'make sync-tutorial-embed'."; exit 1)
	@echo "  OK: no drift"

# The build checks plus the fragment-link check.
check-tutorial-build:
	@python3 scripts/check_tutorial_build.py

# The deck against the content standard: pins, Nav lines, Honest State, sources.
lint-tutorial:
	@python3 scripts/check_tutorial_content.py

# Everything CI runs: build, drift gate, build checks, content checks.
check-tutorial: sync-tutorial-embed verify-tutorial-embed check-tutorial-build lint-tutorial

# Browser check: open http://localhost:8000/ at a viewport of 980px or wider.
serve-tutorial:
	@cd build/tutorial-static && python3 -m http.server 8000

# A self-contained archive that works by unzipping and opening index.html.
tutorial-zip: sync-tutorial-embed
	@rm -f $(TUTORIAL_ZIP)
	@(cd build && zip -qr ../$(TUTORIAL_ZIP) tutorial-static)
	@du -h $(TUTORIAL_ZIP)
# <<< repo-tutorial <<<
