// portcullis - deterministic port from directory path
// Usage: import { getPort } from 'portcullis'
import { createHash } from "crypto";

export function getPort(dir = process.cwd(), { min = 3000, max = 9999 } = {}) {
  const hash = createHash("sha1").update(dir).digest("hex").slice(0, 4);
  const range = max - min + 1;
  return (parseInt(hash, 16) % range) + min;
}

export default getPort;
