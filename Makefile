PROJECT_NAME ?= my-app
VERSION      ?= 1.0.0

# Toolchain selected by make init-project; the production image uses the same one
RUST_VERSION := $(shell sed -n 's/.*RUST_VERSION: "\(.*\)"/\1/p' .devcontainer/docker-compose.yml)

# The Makefile orchestrates; the scripts do the work and can also run alone.
#   make init   on the host, before the first build: asks the configuration
#               questions and writes .devcontainer/* (.devcontainer/init/)
#   make setup  inside the dev container, run once by postCreateCommand:
#               applies that configuration (.devcontainer/setup/)
INIT  := .devcontainer/init
SETUP := .devcontainer/setup

.PHONY: help
help:
	@echo "Initialization (host, before opening the container):"
	@echo "  init               Run every init step below, then offer to open VS Code"
	@echo "  init-env           Create .devcontainer/.env.local from .env.example (if missing)"
	@echo "  init-project       Project name, Rust version and timezone"
	@echo "  init-git           Git identity, origin URL and initial branch"
	@echo "  init-ai            Claude Code, ECC and add-ons (+ CLAUDE.local.md)"
	@echo "  init-ruflo         Ruflo profile"
	@echo "  init-summary       Show the current configuration and the manual steps left"
	@echo "  init-open          Open VS Code inside the dev container"
	@echo ""
	@echo "Container setup (inside the dev container; postCreateCommand runs make setup):"
	@echo "  setup              Run every setup step below (AI tooling and Ruflo never fail it)"
	@echo "  setup-git          Repository, Git identity, origin and develop branch"
	@echo "  setup-private      Private Git dependencies (only when configured)"
	@echo "  setup-volumes      Fix the ownership of the named volumes"
	@echo "  ai-setup           Install/repair optional AI tooling"
	@echo "  ruflo-setup        Install or verify the selected Ruflo profile"
	@echo "  setup-rust         Show the toolchain and fetch the project's dependencies"
	@echo "  setup-shell        fish configuration and default shell"
	@echo ""
	@echo "Project (inside the dev container):"
	@echo "  new                Create the Cargo project here: TYPE=app|lib|workspace"
	@echo "                     [NAME=my-app] [ARGS=\"cargo new options\"]"
	@echo "  deps               Fetch the locked dependencies"
	@echo "  deps-update        Update the dependencies within the Cargo.toml requirements"
	@echo "  compile            Compile every target, warnings as errors"
	@echo "  run                Run the application ([BIN=name] [ARGS=\"program arguments\"])"
	@echo "  clean              Remove target/"
	@echo ""
	@echo "Quality (inside the dev container):"
	@echo "  format             Format the code"
	@echo "  format-check       Check the formatting without writing"
	@echo "  test               Run tests (ARGS=\"test_name\")"
	@echo "  coverage           Run tests with a coverage report (target/llvm-cov/html)"
	@echo "  lint               Static analysis with Clippy, warnings as errors"
	@echo "  doc                Build the documentation, warnings as errors"
	@echo "  security           Audit dependencies with cargo-deny (deny.toml)"
	@echo "  check              Every check above except coverage, stopping at the first failure"
	@echo ""
	@echo "Production:"
	@echo "  release            Build the optimized binaries (inside the dev container)"
	@echo "  build              Build the production image (Dockerfile; on the host)"
	@echo "  deploy             Push the production image (scripts/sh/deploy.sh; on the host)"
	@echo ""
	@echo "AI tooling (inside the dev container):"
	@echo "  ai                 Start Claude Code with Sonnet and an Opus advisor"
	@echo "  ai-polaris         Coordinate open sessions in the main checkout"
	@echo "  ai-sirius          Backend: domain, async tasks, persistence, APIs (new worktree)"
	@echo "  ai-vega            Frontend with a web UI; adapters and integrations without (new worktree)"
	@echo "  ai-nash            Review the integrated diff (optional fifth terminal)"
	@echo "  ai-rigel           Test acceptance criteria and regressions"
	@echo "  ai-test            Run offline orchestration tests (Node.js)"
	@echo "  ai-test-cli        Exercise Claude Code with a simulated local provider"
	@echo "  ruflo-status       Check the profile and native storage"

# --- Initialization (host) ------------------------------------------------------
# Each step saves its answers when it finishes and offers the current values as
# defaults, so any step can be re-run alone. Steps run in the order listed.
.PHONY: init init-env init-project init-git init-ai init-ruflo init-summary init-open
init: init-project init-git init-ai init-ruflo
	@sh $(INIT)/summary.sh
	@sh $(INIT)/open.sh --ask

init-env:
	@sh $(INIT)/env.sh

# Both steps write .devcontainer/.env.local
init-project init-git: init-env

init-project:
	@sh $(INIT)/project.sh

init-git:
	@sh $(INIT)/git.sh

init-ai:
	@sh $(INIT)/ai.sh

init-ruflo:
	@sh $(INIT)/ruflo.sh

init-summary:
	@sh $(INIT)/summary.sh

init-open:
	@sh $(INIT)/open.sh

# --- Container setup ------------------------------------------------------------
# Order matters: Git first, the volume ownership before anything writes to the
# volumes, private access before the dependencies, the login shell last. AI
# tooling and Ruflo are optional: their failure is reported and the setup goes
# on (retry with make ai-setup or make ruflo-setup).
.PHONY: setup setup-git setup-private setup-volumes setup-rust setup-shell require-container
setup: setup-git setup-volumes
	@$(MAKE) --no-print-directory ai-setup \
		|| echo "  AI tooling setup incomplete (see messages above). Retry with: make ai-setup"
	@$(MAKE) --no-print-directory ruflo-setup \
		|| echo "  Optional Ruflo setup failed. Retry with: make ruflo-setup"
	@$(MAKE) --no-print-directory setup-private setup-rust setup-shell
	@echo ""
	@echo "> Setup completed successfully"
	@[ ! -f Cargo.toml ] || echo "  Run: make run"
	@if [ ! -f Cargo.toml ] || [ -f scripts/sh/starter.sha256 ]; then \
		echo "  Create your project: make new   (replaces the starter; options: make help)"; \
	fi

# These steps change global Git, shell and system settings: never on the host
setup-git setup-private setup-volumes setup-rust setup-shell: require-container

require-container:
	@[ -f /.dockerenv ] || [ -f /run/.containerenv ] || { \
		echo "make $(MAKECMDGOALS) runs inside the dev container; on the host use make init." >&2; exit 1; }

setup-git:
	@sh $(SETUP)/git.sh

setup-private:
	@sh $(SETUP)/private.sh

# Also runs on every container start (postStartCommand)
setup-volumes:
	@sh .devcontainer/post-start.sh

setup-rust:
	@sh $(SETUP)/rust.sh

setup-shell:
	@sh $(SETUP)/shell.sh

# --- Project --------------------------------------------------------------------
# TYPE, NAME and ARGS are read by make new. ARGS also reaches cargo test and the
# program started by make run; BIN selects one of several binaries.
TYPE ?= app
NAME ?=
ARGS ?=
BIN  ?=
export BIN

.PHONY: new
new:
	@TYPE="$(TYPE)" NAME="$(NAME)" sh scripts/sh/new-project.sh $(ARGS)

.PHONY: require-project
require-project:
	@[ -f Cargo.toml ] || { echo "No Cargo.toml here. Create the project with: make new" >&2; exit 1; }

.PHONY: deps deps-update compile run clean
deps deps-update compile run clean: require-project

deps:
	@cargo fetch --locked

deps-update:
	@cargo update

compile:
	@CARGO_BUILD_WARNINGS=deny cargo build --workspace --all-targets

run:
	@cargo run $(if $(BIN),--bin $(BIN)) -- $(ARGS)

# Keeps the crate cache in ~/.cargo
clean:
	@cargo clean

# --- Quality --------------------------------------------------------------------
.PHONY: format format-check test coverage lint doc security check
format format-check test coverage lint doc security check: require-project

format:
	@cargo fmt --all

format-check:
	@cargo fmt --all --check

test:
	@cargo test --workspace $(ARGS)

coverage:
	@cargo llvm-cov --workspace --html
	@cargo llvm-cov report --summary-only

lint:
	@cargo clippy --workspace --all-targets -- -D warnings

doc:
	@RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps

security:
	@cargo deny check

# Recursive calls keep the order, even with make -j
check:
	@for step in format-check compile lint test doc security; do \
		echo "> make $$step"; $(MAKE) --no-print-directory $$step ARGS= || exit 1; \
	done

# --- Production -----------------------------------------------------------------
.PHONY: release
release: require-project
	@sh scripts/sh/release.sh

.PHONY: build
build: require-project
	@scripts/sh/build.sh $(PROJECT_NAME) $(VERSION) $(RUST_VERSION)

.PHONY: deploy
deploy:
	@scripts/sh/deploy.sh $(PROJECT_NAME) $(VERSION)

# --- AI tooling -----------------------------------------------------------------
.PHONY: ai
ai:
	@claude --model sonnet --advisor opus

.PHONY: ai-polaris ai-sirius ai-vega ai-rigel ai-nash
ai-polaris ai-sirius ai-vega ai-rigel ai-nash:
	@sh scripts/sh/ai-session.sh $(@:ai-%=%)

.PHONY: ai-test
ai-test:
	@node --test .claude/tests/*.cjs

.PHONY: ai-test-cli
ai-test-cli:
	@node --test .claude/tests/cli/smoke.cjs

.PHONY: ai-setup
ai-setup: setup-volumes
	@sh $(SETUP)/ai.sh

.PHONY: ruflo-setup ruflo-status
ruflo-setup:
	@sh .devcontainer/ruflo.sh setup

ruflo-status:
	@sh .devcontainer/ruflo.sh status
