export default async function list() {
  return check(await call("GET", "/v1/sessions"), "Listing sessions");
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
