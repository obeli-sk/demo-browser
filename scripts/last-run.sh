#!/usr/bin/env bash
# Usage: last-run.sh <key> [value]
# Prints value, or else the key from the run that `just todoapp-multistep` saved.
set -euo pipefail
cd "$(dirname "$0")/.."
if [ -n "${2:-}" ]; then
  printf '%s\n' "$2"
elif [ -f .multistep.json ]; then
  jq -er ".$1" .multistep.json
else
  printf 'Pass the %s ID, or start a run with `just todoapp-multistep` first\n' "$1" >&2
  exit 1
fi
