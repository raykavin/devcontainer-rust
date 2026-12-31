#!/bin/sh
# Shows the toolchain and fetches the project's dependencies (runs inside the
# container). Rust, its components, cargo-deny and cargo-llvm-cov come with the
# image (.devcontainer/Dockerfile).
#
# Run by `make setup`; safe to re-run:  make setup-rust
set -e

log()  { echo "> $*"; }
info() { echo "  $*"; }

cd "$(dirname "$0")/../.."

log "Rust toolchain"
for tool in rustc cargo "cargo clippy" "cargo fmt" "cargo deny" "cargo llvm-cov"; do
  info "$($tool --version)"
done

if [ -f Cargo.toml ]; then
  log "Fetching dependencies"
  cargo fetch
else
  info "No Cargo.toml yet. Create the project with: make new"
fi
