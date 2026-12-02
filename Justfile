set positional-arguments := true
# obelisknet-local's address; the cloud sets BROWSER_URL itself.
export BROWSER_URL := env("BROWSER_URL", "http://127.0.0.1:9195")

# Obelisk and the local browser service, both with $OBELISK_API_TOKEN.
serve:
  ./scripts/serve.sh

verify:
  obelisk server verify --skip-db --server-config server.toml --app-config app.toml --deployment deployment.toml

todoapp task:
  obelisk execution submit --follow demo:browser/todoapp.run -- "$(jq -cn --arg value "$1" '$value')"

# Opens a session and leaves its steps paused; the other recipes default to this run.
todoapp-multistep task pause_seconds="0":
  @./scripts/start-multistep.sh "$(jq -cn --arg value "$1" '$value')" "$2"

# Runs the next step of the steps workflow.
advance steps="":
  @id=$(./scripts/last-run.sh steps "$1") && obelisk execution advance "$id"

unpause steps="":
  @id=$(./scripts/last-run.sh steps "$1") && obelisk execution unpause "$id"

# Cancels the steps; the supervisor still closes the session.
cancel steps="":
  @id=$(./scripts/last-run.sh steps "$1") && obelisk execution cancel "$id"

# Open browser sessions and the executions that started them.
sessions:
  @obelisk execution submit --follow --json demo:browser/session.list | jq -s '.[-1].ok | fromjson'

# What a session loaded, was refused, and ran.
log session="":
  @id=$(./scripts/last-run.sh session "$1") && obelisk execution submit --follow --json demo:browser/session.log -- "$(jq -cn --arg value "$id" '$value')" | jq -s '.[-1].ok | fromjson'

e2e:
  ./scripts/e2e.sh
