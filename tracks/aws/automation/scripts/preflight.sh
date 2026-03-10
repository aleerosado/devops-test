#!/usr/bin/env bash
set -euo pipefail

for cmd in terraform kubectl python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "missing dependency: $cmd"
    exit 1
  fi
done

echo "aws preflight checks OK"
