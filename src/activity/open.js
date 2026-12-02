// Starts a debug session, which may load only this app's `debug` server.
export default async function open(ttl_s) {
  const created = await call("POST", "/v1/sessions", { body: { ttl_s, target: "debug" } });
  return JSON.parse(check(created, "Starting a session")).id;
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
