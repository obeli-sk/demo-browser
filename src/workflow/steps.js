import * as config from "demo:browser/config";
import * as session from "demo:browser/session";
import * as obelisk from "obelisk:workflow@1.0.0";

const TASKS = `[...document.querySelectorAll("#items li")].map((item) => item.textContent)`;

// Drives the session that multistep.js opened, one batch per activity; cancelling it leaves
// closing the session to that parent.
export default function runCancellable(id, task, pause_seconds) {
  const key = (step) => `${obelisk.executionIdCurrent()}/${step}`;
  const page = `${config.debugBaseUrl()}/`;
  const added = JSON.parse(session.steps(id, key("add"), JSON.stringify([
    { op: "goto", url: page },
    { op: "fill", locator: { label: "Task" }, value: task },
    { op: "click", locator: { role: "button", name: "Add task" } },
    { op: "evaluate", expression: TASKS },
  ])));
  if (!added.results.at(-1).value.includes(task)) throw "the task did not appear in the page";

  if (pause_seconds > 0) obelisk.sleep({ seconds: pause_seconds });

  // The page stays open between activities, so the task is still there.
  const read = JSON.parse(session.steps(id, key("read"), JSON.stringify([
    { op: "evaluate", expression: TASKS },
  ])));
  return { title: read.title, tasks: read.results[0].value };
}
