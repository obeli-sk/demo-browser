// Runs one batch; a retry with the same key gets the stored result instead of running it again.
export default async function steps(session, idempotency_key, steps) {
  const batch = JSON.parse(check(
    await call("POST", `/v1/sessions/${session}/steps`, {
      body: { steps: JSON.parse(steps) },
      headers: { "idempotency-key": idempotency_key },
    }),
    "Running steps",
  ));
  const failed = batch.results.find((result) => result.error);
  if (failed) throw `${failed.op} failed: ${failed.error}`;
  if (batch.denied_requests.length) throw `Denied: ${batch.denied_requests.join(", ")}`;
  return JSON.stringify(batch);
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
