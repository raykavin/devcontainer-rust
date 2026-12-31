#!/bin/sh
# Creates the Cargo project at the repository root with cargo new.
#
#   make new                    application (binary)
#   make new TYPE=lib           library
#   make new TYPE=workspace     several crates under crates/, starting with one
#                               application
#
# NAME defaults to PROJECT_NAME in kebab-case; ARGS goes to cargo new. The
# project is generated in a temporary directory: files that already exist here
# (README.md, .gitignore, ...) are kept. The Hello World starter is replaced
# only while all of its files are unchanged.
# Crates get publish = false, so they cannot reach crates.io by accident and
# need no license for cargo-deny, and unsafe code is denied until a crate
# allows it explicitly.
set -eu

fail() { echo "make new: $*" >&2; exit 1; }
log()  { echo "> $*"; }
info() { echo "  $*"; }

cd "$(dirname "$0")/../.."
root=$(pwd)
type=${TYPE:-app}
name=${NAME:-$(printf '%s' "${PROJECT_NAME:-my-app}" | tr 'A-Z.' 'a-z-')}

case "$type" in
  app) flag=--bin ;;
  lib) flag=--lib ;;
  workspace) flag=--bin ;;
  *) fail "unknown TYPE '$type' (app, lib or workspace)." ;;
esac

# starter.sha256 lists the files of the starter project. Cargo.lock is not in
# it, because fetching dependencies may change it.
manifest=scripts/sh/starter.sha256
replace_starter=false
if [ -e Cargo.toml ]; then
  if [ ! -f "$manifest" ] || ! sha256sum --check --status "$manifest" 2> /dev/null; then
    fail "Cargo.toml already exists and is not the unchanged starter project. Nothing was changed."
  fi
  for dir in src tests benches examples crates; do
    [ -d "$dir" ] || continue
    extra=$(find "$dir" -type f | while IFS= read -r file; do
      grep -qF "  $file" "$manifest" || echo "$file"
    done)
    [ -z "$extra" ] || fail "these files are not part of the starter project; move them first. Nothing was changed.
$extra"
  done
  replace_starter=true
fi
command -v cargo > /dev/null 2>&1 || fail "Cargo not found; run it inside the dev container."
printf '%s' "$name" | grep -Eq '^[a-z][a-z0-9_-]*$' ||
  fail "invalid name '$name': start with a letter; use lowercase letters, digits, '-' and '_' (NAME=...)."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/project"
cd "$tmp/project"

log "Creating $name ($type)"
if [ "$type" = workspace ]; then
  # cargo new makes new crates inherit these values
  cat > Cargo.toml <<'EOF'
[workspace]
resolver = "3"
members = ["crates/*"]

[workspace.package]
version = "0.1.0"
edition = "2024"
publish = false

[workspace.lints.rust]
unsafe_code = "deny"
EOF
  cargo new --vcs none "$flag" "$@" "crates/$name" || fail "cargo new failed."
else
  cargo init --vcs none "$flag" --name "$name" "$@" . || fail "cargo init failed."
  sed -i 's/^edition = .*/&\npublish = false/' Cargo.toml
  printf '\n[lints.rust]\nunsafe_code = "deny"\n' >> Cargo.toml
fi
cargo generate-lockfile || fail "could not create Cargo.lock."
cargo fmt --all

if [ "$replace_starter" = true ]; then
  log "Removing the unchanged starter project"
  (
    cd "$root"
    grep -v '^#' "$manifest" | while read -r _ file; do rm -f "$file"; done
    rm -f Cargo.lock "$manifest"
    find src tests -depth -type d -empty -delete
  )
fi

log "Copying the project to $root"
find . -type f > "$tmp/files"
while IFS= read -r file; do
  file=${file#./}
  if [ -e "$root/$file" ]; then
    info "Kept the existing $file"
  else
    mkdir -p "$root/$(dirname "$file")"
    cp "$file" "$root/$file"
  fi
done < "$tmp/files"

log "Project $name created"
info "Next: make check"
[ "$type" = lib ] || info "Run it with: make run"
[ "$type" != lib ] || info "To publish it, remove publish = false and add license and description to Cargo.toml"
[ "$type" != workspace ] || info "Add crates with: cargo new --lib crates/my-lib"
