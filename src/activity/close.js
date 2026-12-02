// Ends the session; one that already ended (404, 410) counts as closed.
export default async function close(session) {
  const deleted = await call("DELETE", `/v1/sessions/${session}`);
  if (deleted.status !== 404 && deleted.status !== 410) check(deleted, "Closing the session");
}

async function call(method, path, { body, headers = {} } = {}) {
  const root = process.env.BROWSER_URL?.replace(/\/$/, "");
  if (!root) throw "BROWSER_URL is not set";
  const response = await fetch(`${root}${path}`, {
    method,
    headers: body === undefined ? headers : { "content-type": "application/json", ...headers },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await response.text();
  return { status: response.status, ok: response.ok, text };
}

function check({ status, ok, text }, what) {
  if (!ok) throw `${what}: HTTP ${status}: ${text}`;
  return text;
}
