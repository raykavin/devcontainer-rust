#!/bin/sh
# Builds the optimized binaries. Used by make release and by the Dockerfile.
#
# Usage: ./release.sh [output-directory]
# With a directory, copies the binaries there and links one of them as "app",
# the stable command name of the production image. BIN selects the binary when
# the project has more than one.
set -eu
cd "$(dirname "$0")/../.."
out=${1:-}

messages=$(mktemp)
trap 'rm -f "$messages"' EXIT
cargo build --release --locked ${BIN:+--bin "$BIN"} \
  --message-format=json-render-diagnostics > "$messages"
binaries=$(sed -n 's/.*"executable":"\([^"]*\)".*/\1/p' "$messages")
[ -n "$binaries" ] || { echo "This project builds no binary." >&2; exit 1; }

if [ -z "$out" ]; then
  echo "Release binaries:"
  echo "$binaries" | sed 's/^/  /'
  exit 0
fi

if [ "$(echo "$binaries" | wc -l)" -ne 1 ]; then
  echo "The project builds several binaries. Select one with BIN=<name>:" >&2
  echo "$binaries" | sed 's|.*/|  |' >&2
  exit 1
fi
mkdir -p "$out"
cp "$binaries" "$out/"
ln -s "$(basename "$binaries")" "$out/app"
