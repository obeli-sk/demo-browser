#!/usr/bin/env bash
# Runs the local browser service and Obelisk with one API token, so browser denials show up as
# system events.
set -euo pipefail
cd "$(dirname "$0")/.."
export OBELISK_API_TOKEN=${OBELISK_API_TOKEN:-$(obelisk generate token)}
export BROWSER_URL=${BROWSER_URL:-http://127.0.0.1:9195}
printf 'In other shells: export OBELISK_API_TOKEN=%s\n' "$OBELISK_API_TOKEN" >&2

obelisknet-local browser --app app.toml &
browser=$!
trap 'kill $browser 2>/dev/null; wait $browser' EXIT
obelisk server run --dev --server-config server.toml --app-config app.toml --deployment deployment.toml
