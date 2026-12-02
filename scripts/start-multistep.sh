#!/usr/bin/env bash
# Usage: start-multistep.sh <json-task> <pause-seconds>
# Opens the session, then leaves the steps workflow paused for `just advance` and lets the
# supervisor run. Prints the run's IDs and saves them for the other recipes in .multistep.json.
set -euo pipefail

ffqn=demo:browser/todoapp-multistep.run
steps_ffqn=demo:browser/todoapp-steps.run-cancellable
api=${OBELISK_API_URL:-http://127.0.0.1:5005}
api=${api%/}

# Shows a command's output only when it fails.
quiet() {
  local out
  out=$("$@" 2>&1) || { printf '%s\n' "$out" >&2; return 1; }
}

get() {
  curl -fsS -H "Authorization: Bearer $OBELISK_API_TOKEN" -H accept:application/json "$api/v1/$1"
}

execution_id=$(obelisk generate execution-id)
quiet obelisk execution submit --paused --execution-id "$execution_id" "$ffqn" -- "$@"
# First step: open the session.
quiet obelisk execution advance "$execution_id"

# The supervisor can take its next step once the session's ID is recorded.
session=
for _ in $(seq 1 120); do
  session=$(get "executions/$execution_id/responses?length=100" \
    | jq -r '[.responses[].event.event.event | select(.child_execution_id) | .result.ok.value] | first // empty')
  if [ -n "$session" ]; then break; fi
  sleep 0.25
done
if [ -z "$session" ]; then
  printf 'The session did not open. Check: obelisk execution logs --show-derived %s\n' "$execution_id" >&2
  exit 1
fi

# Second step: submit the steps workflow, created paused, and the session timeout.
quiet obelisk execution advance --pause-submitted-executions "$execution_id"
steps_id=
for _ in $(seq 1 40); do
  steps_id=$(get "executions?show_derived=true&execution_id_prefix=$execution_id&function=$steps_ffqn" \
    | jq -r '.[0].execution_id // empty')
  if [ -n "$steps_id" ]; then break; fi
  sleep 0.25
done
if [ -z "$steps_id" ]; then
  printf 'The steps workflow was not submitted. Check: obelisk execution logs --show-derived %s\n' "$execution_id" >&2
  exit 1
fi
quiet obelisk execution unpause "$execution_id"

jq -n --arg session "$session" --arg steps "$steps_id" --arg supervisor "$execution_id" \
  '{$session, $steps, $supervisor}' | tee .multistep.json
