#!/usr/bin/env bash
# Runs `obelisknet-local serve` (the browser integration) and Obelisk with one API token, so browser denials show up as
# system events.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${OBELISK_API_TOKEN:?Set it first: export OBELISK_API_TOKEN=\$(obelisk generate token)}"
export BROWSER_URL=${BROWSER_URL:-http://127.0.0.1:9195}

obelisknet-local serve --app app.toml --server-config server.toml &
browser=$!
trap 'kill $browser 2>/dev/null; wait $browser' EXIT
obelisk server run --dev --server-config server.toml --app-config app.toml --deployment deployment.toml
