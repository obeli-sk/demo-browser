# demo-browser

Drive a headless browser from durable [Obelisk](https://obeli.sk) workflows written in JavaScript,
with the [cloud browser](https://obeli.sk/docs/latest/cloud-browser/) integration. The workflows
add a task to a task-list page and return the page's title and tasks:

```json
{"title": "Browser task list", "tasks": ["Buy milk"]}
```

- **Single step** (`todoapp.run`): open a browser session, run one batch of Playwright-style steps,
  and close the session.
- **Multi step** (`todoapp-multistep.run`): keep the session open across activities and walk the
  workflow one step at a time while you read what the browser did. A supervisor workflow closes
  the session on success, failure, cancellation, or after 50 minutes.

The page is a webhook of the app itself, served on the `debug` server, which listens only on
loopback and which only debug sessions may load. The demo needs no external site, and the
browser policy in `app.toml` allows nothing else. The host decides the server's address:
`app.toml` names it as `${DEBUG_BASE_URL}`, and the workflows read it from the
`config.debug-base-url` activity.

## How it works

```
todoapp-multistep.run (supervisor)
 ├── session.open ──────────────> POST   $BROWSER_URL/v1/sessions          {"target": "debug"}
 ├── todoapp-steps.run-cancellable
 │    ├── config.debug-base-url ─> the debug server's address
 │    ├── session.steps "add" ──> POST   $BROWSER_URL/v1/sessions/{id}/steps
 │    │                            goto $DEBUG_BASE_URL/ ── page webhook (debug server)
 │    │                            fill, click, evaluate
 │    └── session.steps "read" ─> POST   $BROWSER_URL/v1/sessions/{id}/steps
 └── session.close ─────────────> DELETE $BROWSER_URL/v1/sessions/{id}
```

- Each activity sends one request to the browser service at `BROWSER_URL`; the workflow decides
  the next batch from the result.
- Each batch carries an `Idempotency-Key` derived from the execution ID, so a retried activity gets
  the stored result instead of running the steps twice.
- The session lives outside the execution log. The page stays loaded between batches, which is why
  the second batch still sees the task. A session ends on close, at its TTL, or when the browser
  service restarts.
- Steps, status and logs are available only within the root execution that created the session.
  Other executions can list or close open sessions for cleanup.

In the cloud, the browser service runs on the app's VM. Locally,
[obelisknet-local](https://github.com/obeli-sk/obelisknet-local) runs the same service with the
same Lightpanda browser.

## Run locally

You need [Nix](https://nixos.org/download/). The local browser service runs on x86_64 Linux.

The Obelisk server and the CLI in your other shells must share one API token.

- **With [direnv](https://direnv.net/):** `cp .envrc-example .envrc && direnv allow`. It enters the
  dev shell and keeps one token in `.obelisk-token` for every shell in this directory.
- **Without direnv:** run `nix develop` in each shell, and export the same token in each one:

  ```sh
  export OBELISK_API_TOKEN=$(obelisk generate token)  # Once, then paste the value in other shells.
  ```

Start Obelisk and the browser service:

```sh
just serve
```

In a second shell, run the single-step workflow:

```sh
just todoapp 'Buy milk'
```

Obelisk's Web UI is at <http://127.0.0.1:8080>.

## Step through a session

```sh
just todoapp-multistep 'Buy milk'
```

```json
{
  "session": "bc39068d...",
  "steps": "E_01M8VTR7FA6PPFSR7SM9FSE9CF.n:session_1",
  "supervisor": "E_01M8VTR7FA6PPFSR7SM9FSE9CF"
}
```

The session is open and the steps workflow is paused before its first batch. The IDs are saved in
`.multistep.json`, and the following recipes use them unless you pass an ID:

```sh
just advance   # Run the next batch: add the task, then read the list.
just sessions  # Open sessions and the executions that started them.
just unpause   # Run the remaining steps.
just cancel    # Stop the steps; the supervisor still closes the session.
```

Read a session log through an activity in its creating execution tree. Browser request denials
also appear as Obelisk system events, which you can inspect outside that execution.

Pass a pause to sleep between the two batches, for example `just todoapp-multistep 'Buy milk' 30`.
Restarting `just serve` during the pause ends the session, as a restart of the cloud VM does: the
workflow resumes, its next batch fails, and the supervisor reports the error.

## Deploy to Obelisk Cloud

```sh
obelisk generate app-name --update-app-config   # Writes a unique name to app.toml.
obelisk cloud app push
obelisk cloud app execution submit --follow demo:browser/todoapp.run -- '"Buy milk"'
```

To leave `app.toml` unchanged, replace the first command with
`export OBELISK_APP_NAME=$(obelisk generate app-name)`. The exported name takes precedence over
`app_name` in `app.toml`, so keep it exported, or pass `--app NAME`, for later `obelisk cloud`
commands.

The cloud binds `BROWSER_URL` to the browser service, runs the `debug` server on the VM's
loopback and sets `DEBUG_BASE_URL` to its address. A browser needs at least 512 MiB of `cloud.memory`.

## Files

| Path | Contents |
| --- | --- |
| `src/workflow/run.js` | The single-step workflow |
| `src/workflow/multistep.js`, `steps.js` | The session supervisor and its steps |
| `src/activity/` | One request to the browser service each, and the debug server's address |
| `src/webhook/page.js` | The task-list page |
| `app.toml` | The browser integration and what the browser and components may reach |
| `deployment.toml` | Components and their outbound HTTP |
| `server.toml` | The local `debug` server and integration origin |

Run `just verify` to check the configuration, and `just test-e2e` to run both workflows against a fresh
server and check that no session is left open.
