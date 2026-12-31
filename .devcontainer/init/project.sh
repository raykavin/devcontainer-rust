#!/bin/sh
# Project identity and toolchain: project name, Rust version and timezone.
#
# Writes:
#   .devcontainer/.env.local          PROJECT_NAME, TZ
#   .devcontainer/devcontainer.json   container display name
#   .devcontainer/docker-compose.yml  container_name and the RUST_VERSION and TZ
#                                     build args
#
# Usage: make init-project   (needs .env.local: make init-env)
. "$(dirname "$0")/lib.sh"
require_env_file

# Tags of the official rust image. Only the latest stable release receives
# fixes; the previous one is offered for projects that cannot update yet.
RUST_KNOWN="1.101 1.100"

section "Project"
CUR_TZ="$(env_get TZ)"
[ -n "$CUR_TZ" ] || CUR_TZ="$(compose_get TZ)"

PROJECT_NAME=$(ask_match "Project name" "$(env_get PROJECT_NAME)" \
  '^[A-Za-z0-9][A-Za-z0-9_.-]*$' "letters, digits, '.', '_' or '-'")
RUST_VERSION=$(ask_choice "Rust version" "$RUST_KNOWN" "$(compose_get RUST_VERSION)")
TIMEZONE=$(ask_match "Timezone" "$CUR_TZ" '^[A-Za-z0-9_+/-]+$' "e.g. America/Sao_Paulo")

log "Updating $ENV_FILE"
env_set PROJECT_NAME "$PROJECT_NAME"
env_set TZ           "$TIMEZONE"

log "Updating $DEVCONTAINER_JSON"
sed_inplace "$DEVCONTAINER_JSON" -e "s|\"name\": \"[^\"]*\"|\"name\": \"$PROJECT_NAME DevContainer (Rust)\"|"

log "Updating $COMPOSE_FILE"
sed_inplace "$COMPOSE_FILE" -e "s|container_name: .*|container_name: dev_$PROJECT_NAME|"
compose_set RUST_VERSION "$RUST_VERSION"
compose_set TZ           "$TIMEZONE"
