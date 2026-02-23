const { getPort } = require("./portcullis.js");
const assert = require("assert");

const vectors = [
  ["", 9865],
  ["/", 5905],
  ["/tmp", 3897],
  ["/home/user/project", 6709],
  ["/home/user/api", 5852],
  ["/home/user/web", 5471],
  ["/app", 6125],
  ["/workspace/frontend", 9080],
  ["/workspace/backend", 3097],
];

let passed = 0;
for (const [dir, expected] of vectors) {
  const result = getPort(dir);
  assert.strictEqual(result, expected, `${dir}: expected ${expected}, got ${result}`);
  passed++;
}

// Custom range
const customResult = getPort("/tmp", { min: 4000, max: 4999 });
assert.strictEqual(customResult, 4897, `/tmp with range 4000-4999: expected 4897, got ${customResult}`);
passed++;

console.log(`All ${passed} tests passed`);
