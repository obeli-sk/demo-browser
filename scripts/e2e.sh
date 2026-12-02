#!/usr/bin/env bash
# Runs both workflows against the local browser service and checks that no session is left open.
set -euo pipefail
cd "$(dirname "$0")/.."

export OBELISK_API_TOKEN=$(obelisk generate token)
export BROWSER_URL=http://127.0.0.1:9195
log=$(mktemp)
pids=()
cleanup() {
  local status=$?
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  if [ "$status" -ne 0 ]; then cat "$log" >&2; fi
  rm -f "$log"
}
trap cleanup EXIT

obelisknet-local browser --app app.toml --server-config server.toml >>"$log" 2>&1 &
pids+=($!)
obelisk server run --server-config server.toml --app-config app.toml --deployment deployment.toml >>"$log" 2>&1 &
pids+=($!)
ready=false
for _ in $(seq 1 600); do
  # The browser service answers 400 to a request without an execution ID.
  if curl -fsS -H "Authorization: Bearer $OBELISK_API_TOKEN" http://127.0.0.1:5005/v1/components >/dev/null 2>&1 \
    && curl -fsS http://127.0.0.1:9092/ >/dev/null 2>&1 \
    && [ "$(curl -sS -o /dev/null -w '%{http_code}' "$BROWSER_URL/v1/sessions" 2>/dev/null)" = 400 ]; then
    ready=true
    break
  fi
  for pid in "${pids[@]}"; do kill -0 "$pid" 2>/dev/null || break 2; done
  sleep 1
done
if [ "$ready" != true ]; then
  printf 'Obelisk or the browser service did not start\n' >&2
  exit 1
fi

expected='{title:"Browser task list",tasks:["Buy milk"]}'
result=$(obelisk execution submit --follow --json demo:browser/todoapp.run -- '"Buy milk"')
jq -s -e ".[-1].ok == $expected" <<<"$result" >/dev/null
printf 'Single-step todoapp workflow passed\n'

result=$(obelisk execution submit --follow --json demo:browser/todoapp-multistep.run -- '"Buy milk"' 0)
jq -s -e ".[-1].ok == $expected" <<<"$result" >/dev/null
sessions=$(obelisk execution submit --follow --json demo:browser/session.list | jq -s -r '.[-1].ok')
if ! jq -e '.sessions == []' <<<"$sessions" >/dev/null; then
  printf 'A browser session was left open: %s\n' "$sessions" >&2
  exit 1
fi
printf 'Multi-step todoapp workflow passed\n'
