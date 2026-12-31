#!/bin/sh
# Access to private Git dependencies over HTTPS (runs inside the container).
# Skips itself when GIT_PRIVATE_HOST and GIT_CONFIG_TOKEN are not set in
# .devcontainer/.env.local. Credentials are written only to the container's Git
# configuration, never to the repository. Cargo uses it through the Git CLI
# (CARGO_NET_GIT_FETCH_WITH_CLI in .devcontainer/Dockerfile).
#
# Private registries need no step: Cargo reads CARGO_REGISTRIES_<NAME>_INDEX and
# CARGO_REGISTRIES_<NAME>_TOKEN from the environment.
#
# Run by `make setup`; safe to re-run:  make setup-private
set -e

log()  { echo "> $*"; }
info() { echo "  $*"; }

if [ -n "$GIT_PRIVATE_HOST" ] && [ -n "$GIT_CONFIG_TOKEN" ]; then
  log "Configuring Git access to $GIT_PRIVATE_HOST"
  # Drop entries of a previous token before adding the current one
  git config --global --get-regexp '^url\..*\.insteadof$' 2> /dev/null \
    | while read -r key value; do
        [ "$value" = "https://$GIT_PRIVATE_HOST/" ] || continue
        git config --global --unset-all "$key"
      done
  git config --global \
    url."https://${GIT_CONFIG_DEV_USERNAME:-git}:$GIT_CONFIG_TOKEN@$GIT_PRIVATE_HOST/".insteadOf \
    "https://$GIT_PRIVATE_HOST/"
  info "Git credentials configured"
else
  info "GIT_PRIVATE_HOST / GIT_CONFIG_TOKEN not set, skipping private Git access"
fi
