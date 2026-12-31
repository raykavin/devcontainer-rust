#!/bin/sh
# Builds the production image. Needs Docker, i.e. runs on the host.
#
# Usage: ./build.sh image-name version rust-version   (or: make build)
# Set BIN when the project has more than one binary.
set -eu

if [ "$#" -ne 3 ]; then
  echo "Usage: $0 <image-name> <version> <rust-version, e.g. 1.101>" >&2
  exit 1
fi

cd "$(dirname "$0")/../.."
echo "Building Docker image: $1:$2 (Rust $3)"
docker build -f Dockerfile \
  --build-arg RUST_VERSION="$3" \
  --build-arg BIN="${BIN:-}" \
  -t "$1:$2" .
