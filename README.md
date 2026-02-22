# portcullis

Deterministic `PORT` environment variable based on your working directory. Every folder gets a consistent port — no config needed.

Just `cd` into your project and run your dev server. It works.

## Install

### Zsh plugin (Oh My Zsh)

```sh
git clone https://github.com/douglance/portcullis ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/portcullis
```

Add to your plugins in `~/.zshrc`:

```sh
plugins=(... portcullis)
```

### Zsh plugin (standalone)

```sh
git clone https://github.com/douglance/portcullis ~/.portcullis
echo 'source ~/.portcullis/portcullis.plugin.zsh' >> ~/.zshrc
```

### JS/TS (for config files)

```sh
npm install portcullis
```

## How it works

Portcullis hashes your working directory path into a port number between 3000 and 9999. The same directory always gets the same port.

```
~/projects/api     → PORT=4821
~/projects/web     → PORT=7293
~/projects/admin   → PORT=3517
```

The algorithm is simple and deterministic:

```
sha1(directory)[0:4] → parseInt(hex, 16) % 7000 + 3000
```

Any tool that knows the path can predict the port.

## Framework support

Portcullis uses three strategies to cover every ecosystem — all transparent, no config:

### Reads `PORT` natively

These just work. Nothing to do.

Next.js, Nuxt, Remix, Express, Fastify, SvelteKit, Rails, Puma, Phoenix, Gin, Gunicorn, Bun

### Via env var aliases

Framework-specific env vars are set alongside `PORT` on every `cd`:

| Framework | Env var set |
|-----------|------------|
| Flask | `FLASK_RUN_PORT` |
| Uvicorn / FastAPI | `UVICORN_PORT` |
| Streamlit | `STREAMLIT_SERVER_PORT` |
| Spring Boot | `SERVER_PORT` |
| Quarkus | `QUARKUS_HTTP_PORT` |
| Micronaut | `MICRONAUT_SERVER_PORT` |
| Rocket | `ROCKET_PORT` |
| Laravel | `SERVER_PORT` |
| ASP.NET Core | `ASPNETCORE_HTTP_PORTS` + `ASPNETCORE_URLS` |

### Via flag injection

`pnpm`, `npm`, `yarn`, `bun`, `python`, `deno`, and `dotnet` are wrapped to inject `--port` flags:

| Framework | What gets injected |
|-----------|-------------------|
| Vite | `--port $PORT --strictPort` |
| Astro | `--port $PORT` |
| Angular | `--port $PORT` |
| React Router | `--port $PORT` |
| Django | `0.0.0.0:$PORT` appended to `runserver` |
| Deno | `--port $PORT` on `deno serve` |
| .NET CLI | `--urls http://localhost:$PORT` on `dotnet run` |

## Predictive port resolution

Since the algorithm is deterministic, any tool can compute the port **without portcullis running**. This is the real power — your entire toolchain can agree on a port ahead of time.

### In config files (JS/TS)

```sh
npm install portcullis
```

```js
// vite.config.ts
import { getPort } from "portcullis";

export default defineConfig({
  server: { port: getPort() },
});
```

```js
// playwright.config.ts
import { getPort } from "portcullis";

export default defineConfig({
  webServer: {
    command: "pnpm dev",
    url: `http://localhost:${getPort()}`,
  },
});
```

```js
// cypress.config.ts
import { getPort } from "portcullis";

export default defineConfig({
  e2e: {
    baseUrl: `http://localhost:${getPort()}`,
  },
});
```

### In docker-compose.yml

```yaml
services:
  app:
    ports:
      - "${PORT:-3000}:3000"   # PORT is already set by portcullis
```

### In shell scripts

```sh
# Query port for any directory
portcullis port                          # current directory
portcullis port ~/projects/api           # any directory
portcullis port ~/projects/web           # predictive — doesn't need to cd

# Use in scripts
API_PORT=$(portcullis port ~/projects/api)
WEB_PORT=$(portcullis port ~/projects/web)
curl http://localhost:$API_PORT/health
```

### In nginx

```nginx
upstream api {
    # port computed from ~/projects/api
    server 127.0.0.1:4821;
}
```

### The algorithm in any language

The algorithm is intentionally simple so you can reimplement it anywhere:

**Node.js:**
```js
const { createHash } = require("crypto");
const hash = createHash("sha1").update(dir).digest("hex").slice(0, 4);
const port = (parseInt(hash, 16) % 7000) + 3000;
```

**Python:**
```python
import hashlib
h = hashlib.sha1(dir.encode()).hexdigest()[:4]
port = int(h, 16) % 7000 + 3000
```

**Go:**
```go
h := sha1.Sum([]byte(dir))
n := binary.BigEndian.Uint16(h[:2]) // first 4 hex chars = 2 bytes
port := int(n)%7000 + 3000
```

**Rust:**
```rust
let hash = Sha1::digest(dir.as_bytes());
let n = u16::from_be_bytes([hash[0], hash[1]]);
let port = (n as u32 % 7000) + 3000;
```

**Bash (without portcullis):**
```sh
port=$(( 16#$(echo -n "$PWD" | shasum | cut -c1-4) % 7000 + 3000 ))
```

## Commands

```sh
portcullis              # show current port and status
portcullis port [dir]   # compute port for any directory
portcullis pin 4000     # pin this directory to port 4000
portcullis unpin        # remove pin, go back to hash
portcullis off          # disable PORT in this directory
portcullis on           # re-enable PORT in this directory
portcullis help         # show all commands
```

## Port collisions

`portcullis status` tells you if your port is in use and suggests the next available one:

```
$ portcullis status
directory : /Users/you/projects/api
port      : 4821
source    : hash
in use    : YES (next available: 4822)
```

## Per-directory config

Create a `.port` file to pin a port or disable portcullis in a specific directory:

```sh
echo 4000 > .port   # pin to 4000
echo off > .port    # disable
rm .port            # back to hash
```

Add `.port` to your global gitignore:

```sh
echo .port >> ~/.gitignore
```

## Disable globally

```sh
export PORTCULLIS_DISABLED=1
# or
export PORTCULLIS=0
```

## Custom port range

```sh
export PORTCULLIS_MIN=4000
export PORTCULLIS_MAX=5999
```

Default range is 3000-9999.

## License

MIT
