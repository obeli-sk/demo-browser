import * as session from "demo:browser/session";
import * as obelisk from "obelisk:workflow@1.0.0";

// The `page` webhook on the debug server, the same address in the cloud and locally.
const PAGE = "http://127.0.0.1:9092/";
const TASKS = `[...document.querySelectorAll("#items li")].map((item) => item.textContent)`;

export default function run(task) {
  if (!task || !task.trim()) throw "task must not be empty";
  const id = session.open(300);
  try {
    const batch = JSON.parse(session.steps(id, `${obelisk.executionIdCurrent()}/add`, JSON.stringify([
      { op: "goto", url: PAGE },
      { op: "fill", locator: { label: "Task" }, value: task },
      { op: "click", locator: { role: "button", name: "Add task" } },
      { op: "evaluate", expression: TASKS },
    ])));
    return { title: batch.title, tasks: batch.results.at(-1).value };
  } finally {
    session.close(id);
  }
}
