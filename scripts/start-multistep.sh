#!/usr/bin/env bash
# Usage: start-multistep.sh <json-task> <pause-seconds>
# Opens the session, then leaves the steps workflow paused for `just advance` and lets the
# supervisor run.
set -euo pipefail

ffqn=demo:browser/todoapp-multistep.run
steps_ffqn=demo:browser/todoapp-steps.run-cancellable
api=${OBELISK_API_URL:-http://127.0.0.1:5005}
api=${api%/}

get() {
  curl -fsS -H "Authorization: Bearer $OBELISK_API_TOKEN" -H accept:application/json "$api/v1/$1"
}

execution_id=$(obelisk generate execution-id)
obelisk execution submit --paused --execution-id "$execution_id" "$ffqn" -- "$@" >/dev/null
# First step: open the session.
obelisk execution advance "$execution_id" >/dev/null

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
obelisk execution advance --pause-submitted-executions "$execution_id" >/dev/null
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
obelisk execution unpause "$execution_id" >/dev/null

printf 'Session: %s\nExecution: %s\nSupervisor: %s\n' "$session" "$steps_id" "$execution_id"
