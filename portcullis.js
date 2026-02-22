// portcullis - deterministic port from directory path
// Usage: const { getPort } = require('portcullis')
//    or: import { getPort } from 'portcullis'
const { createHash } = require("crypto");

function getPort(dir, { min = 3000, max = 9999 } = {}) {
  if (dir === undefined) dir = process.cwd();
  const hash = createHash("sha1").update(dir).digest("hex").slice(0, 4);
  const range = max - min + 1;
  return (parseInt(hash, 16) % range) + min;
}

module.exports = { getPort };
module.exports.getPort = getPort;
module.exports.default = getPort;
