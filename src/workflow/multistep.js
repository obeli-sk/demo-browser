import * as session from "demo:browser/session";
import { runCancellableSubmit } from "demo:browser-obelisk-ext/todoapp-steps";
import * as obelisk from "obelisk:workflow@1.0.0";

const SESSION_TIMEOUT = { minutes: 50 };

// Cleanup supervisor (saga): owns the browser session, races the cancellable steps workflow
// against a timeout and always closes the session. https://obeli.sk/docs/latest/patterns/cleanup-supervisor/
export default function multistep(task, pause_seconds) {
  if (!task || !task.trim()) throw "task must not be empty";
  // Outlives the timeout below, so the session ends by close, not by its TTL; max_ttl in app.toml.
  const id = session.open(60 * 60);
  let result = null;
  let error = null;
  try {
    const race = obelisk.createJoinSet({ name: "session" });
    try {
      runCancellableSubmit(race, id, task, pause_seconds);
      const timeout = race.submitDelay(SESSION_TIMEOUT);
      result = race.joinNext();
      if (race.lastId === timeout) error = "session timed out";
    } finally {
      // Cancels whichever of the steps and the timeout is still pending.
      race.close();
    }
  } catch (e) {
    error = e instanceof obelisk.ChildError && e.cancelled ? "session cancelled" : e;
  }

  try {
    session.close(id);
  } catch (e) {
    console.log(`Closing session ${id} failed: ${String(e)}`);
    if (error === null) error = e;
  }
  if (error !== null) throw error;
  return result;
}
