#!/bin/sh
# Runs on every container start, and from make setup-volumes before the setup
# steps write to the named volumes (make setup, make ai-setup).
# Fixes the ownership of a volume only when needed.

for dir in /home/vscode/.claude /home/vscode/.cargo; do
  if [ -d "$dir" ] && [ "$(stat -c %U "$dir")" != "vscode" ]; then
    echo "> Fixing ownership of $dir"
    sudo chown -R vscode:vscode "$dir"
  fi
done
