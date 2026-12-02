# Cloud browser

Drive a headless browser from an [Obelisk](https://obeli.sk) JavaScript workflow with the
[cloud browser](https://obeli.sk/docs/latest/cloud-browser/) integration. The demo adds a task to
a task-list page and returns its title and task list.

- **Single step:** open a browser session, run one batch of Playwright-style steps, and close the
  session.
- **Multi step:** keep a session open across activities, inspect what it did through its session
  log, and advance the workflow one step at a time. A supervisor workflow closes the session on
  success, failure, cancellation, or a 50-minute timeout.

The page is a webhook of the app itself on the loopback `debug` server, so the demo needs no
external site and the browser may load nothing else.

## Run locally

Install Nix. The local browser service,
[obelisknet-local](https://github.com/obeli-sk/obelisknet-local), runs on x86_64 Linux.

```sh
nix develop
just serve
# In other shells: export OBELISK_API_TOKEN=...
```

`just serve` runs Obelisk and the browser service, sharing one API token so that requests the
browser refuses show up as system events. In a second shell, enter `nix develop` and export the
printed token:

```sh
just todoapp 'Buy milk'
# {"title":"Browser task list","tasks":["Buy milk"]}
```

Obelisk's Web UI is at <http://127.0.0.1:8080>.

## Step through a session

```sh
just todoapp-multistep 'Buy milk'
# Session: 2fe5c17d...
# Execution: E_...
# Supervisor: E_...
```

Use the **Execution** ID to control the steps and the **Session** ID to see what the browser did:

```sh
just advance E_...  # Add the task; repeat to read the list and finish.
just log 2fe5c...   # Requests, refusals and batches of the session.
just sessions       # Open sessions and the executions that started them.
just unpause E_...  # Run the remaining steps.
just cancel E_...   # Stop the steps; the supervisor still closes the session.
```

A session lives outside the execution log: restarting `just serve` ends it, as a restart of the
cloud VM does. A workflow that resumes then fails its next step, and the supervisor still closes
the session.

## Deploy to Obelisk Cloud

```sh
obelisk generate app-name   # Writes a unique name to app.toml.
obelisk cloud app push
obelisk cloud app execution submit demo:browser/todoapp.run -- '"Buy milk"'
```

The cloud binds `BROWSER_URL` to the browser service and runs the `debug` server on the VM's
loopback.

## Code and checks

- `src/workflow/run.js`: the single-step workflow.
- `src/workflow/multistep.js` and `steps.js`: the session supervisor and the steps, one batch per
  activity, each with an idempotency key.
- `src/activity/`: one request to the browser service each.
- `src/webhook/page.js`: the task-list page.
- `app.toml`, `deployment.toml`, `server.toml`: the browser policy, components, and the local
  `debug` server.

Run `just verify` to check the deployment and `just e2e` to exercise both workflows and check that
no session is left open.
