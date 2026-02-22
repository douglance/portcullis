# Portcullis Specification

**Version:** 1.0

Portcullis assigns a deterministic port number to a directory path. Given the same path, any implementation in any language must return the same port.

## Algorithm

```
INPUT:  directory  (UTF-8 string, absolute path)
        min        (integer, default 3000)
        max        (integer, default 9999)

1. Compute SHA-1 hash of the directory string (as raw bytes, no trailing newline)
2. Take the first 4 hex characters of the hash digest
3. Parse those 4 characters as a base-16 unsigned integer (range 0x0000–0xFFFF)
4. Compute: port = (integer % (max - min + 1)) + min

OUTPUT: port (integer in range [min, max])
```

## .port file override

Before computing the hash, implementations SHOULD check for a `.port` file in the target directory:

1. If the file contains `off` (after trimming whitespace), return no port / null / error
2. If the file contains a valid integer in range 1024–65535 (after trimming whitespace), return that integer
3. If the file does not exist or contains invalid data, fall through to the hash algorithm

This allows per-directory overrides that all implementations respect.

## Reference implementation (Bash)

```sh
port=$(( 16#$(echo -n "$dir" | shasum | cut -c1-4) % 7000 + 3000 ))
```

## Test vectors

All implementations MUST produce these results with default range (3000–9999):

| Input | SHA-1 prefix | Decimal | Port |
|-------|-------------|---------|------|
| `""` (empty string) | `da39` | 55865 | 9865 |
| `/` | `4209` | 16905 | 5905 |
| `/tmp` | `8c39` | 35897 | 3897 |
| `/home/user/project` | `b28d` | 45709 | 6709 |
| `/home/user/api` | `e5e4` | 58852 | 5852 |
| `/home/user/web` | `adb7` | 44471 | 5471 |
| `/app` | `0c35` | 3125 | 6125 |
| `/workspace/frontend` | `17c0` | 6080 | 9080 |
| `/workspace/backend` | `bfc9` | 49097 | 3097 |

## Custom range test vectors

With `min=4000, max=4999` (range of 1000):

| Input | Port |
|-------|------|
| `/tmp` | 4897 |
| `/home/user/project` | 4709 |
| `/app` | 4125 |

## Implementation requirements

1. **Function signature:** Accept a directory string and optional min/max. Default to `process.cwd()` or equivalent when no directory is provided.
2. **No dependencies:** The SHA-1 implementation must come from the language's standard library. No external packages.
3. **No I/O by default:** The hash computation must be a pure function. Reading `.port` files is an optional secondary function.
4. **Encoding:** The directory string is encoded as UTF-8 bytes before hashing.
5. **Package size:** The published package should be under 5KB (source only, no build artifacts).

## Package naming

All packages should be published as `portcullis` on their respective registries:

| Language | Registry | Package name |
|----------|----------|-------------|
| JavaScript/TypeScript | npm | `portcullis` |
| Python | PyPI | `portcullis` |
| Go | pkg.go.dev | `github.com/douglance/portcullis/go` |
| Rust | crates.io | `portcullis` |
| Ruby | RubyGems | `portcullis` |
| PHP | Packagist | `douglance/portcullis` |
| Elixir | Hex | `portcullis` |
| C# | NuGet | `Portcullis` |
| Java | Maven Central | `io.github.douglance:portcullis` |
