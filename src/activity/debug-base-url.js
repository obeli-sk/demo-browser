// Where the `debug` server listens, which the host decides: workflows read it here.
export default function debugBaseUrl() {
  const base = process.env.DEBUG_BASE_URL;
  if (!base) throw "DEBUG_BASE_URL is not set";
  return base;
}
