set positional-arguments := true
# obelisknet-local's address; the cloud sets BROWSER_URL itself.
export BROWSER_URL := env("BROWSER_URL", "http://127.0.0.1:9195")

# Obelisk and the local browser service; prints the API token to export in other shells.
serve:
  ./scripts/serve.sh

verify:
  obelisk server verify --skip-db --server-config server.toml --app-config app.toml --deployment deployment.toml

todoapp task:
  obelisk execution submit --follow demo:browser/todoapp.run -- "$(jq -cn --arg value "$1" '$value')"

# Opens the session and leaves its steps paused for `just advance`.
todoapp-multistep task pause_seconds="0":
  ./scripts/start-multistep.sh "$(jq -cn --arg value "$1" '$value')" "$2"

advance execution_id:
  obelisk execution advance "$1"

unpause execution_id:
  obelisk execution unpause "$1"

cancel execution_id:
  obelisk execution cancel "$1"

# Open browser sessions and the executions that started them.
sessions:
  obelisk execution submit --follow --json demo:browser/session.list | jq -s '.[-1].ok | fromjson'

# What a session loaded, was refused, and ran.
log session:
  obelisk execution submit --follow --json demo:browser/session.log -- "$(jq -cn --arg value "$1" '$value')" | jq -s '.[-1].ok | fromjson'

e2e:
  ./scripts/e2e.sh
