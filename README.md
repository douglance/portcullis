# portcullis

Deterministic `PORT` environment variable based on your working directory. Every folder gets a consistent port — no config needed.

Just `cd` into your project and run your dev server. It works.

## Install

### Quick (auto-detects your shell)

```sh
git clone https://github.com/douglance/portcullis ~/.portcullis
~/.portcullis/install.sh
```

### Zsh (Oh My Zsh)

```sh
git clone https://github.com/douglance/portcullis ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/portcullis
```

Add to `~/.zshrc`:

```sh
plugins=(... portcullis)
```

### Zsh (standalone)

```sh
echo 'source ~/.portcullis/zsh/portcullis.plugin.zsh' >> ~/.zshrc
```

### Bash

```sh
echo 'source ~/.portcullis/bash/portcullis.bash' >> ~/.bashrc
```

### Fish

```sh
ln -s ~/.portcullis/fish/portcullis.fish ~/.config/fish/conf.d/portcullis.fish
```

### Libraries (for config files and tooling)

| Language | Install |
|----------|---------|
| JavaScript/TypeScript | `npm install portcullis` |
| Python | `pip install portcullis` |
| Go | `go get github.com/douglance/portcullis/go` |
| Rust | `cargo add portcullis` |
| Ruby | `gem install portcullis` |
| PHP | `composer require douglance/portcullis` |
| Elixir | `{:portcullis, "~> 1.0"}` in mix.exs |
| C# | `dotnet add package Portcullis` |
| Java | Maven: `io.github.douglance:portcullis:1.0.0` |

Every library implements the same deterministic algorithm. Same directory = same port, across every language.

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

### Use the library instead of reimplementing

Every library gives you a `getPort(dir)` function. Use it directly:

**Python** (Flask, Django, FastAPI):
```python
from portcullis import get_port
port = get_port()  # uses cwd
```

**Go:**
```go
import portcullis "github.com/douglance/portcullis/go"
port := portcullis.GetPort(dir)
```

**Rust:**
```rust
let port = portcullis::get_port(dir);
```

**Ruby:**
```ruby
require 'portcullis'
port = Portcullis.get_port
```

**C#:**
```csharp
var port = Portcullis.Port.GetPort();
```

**Java:**
```java
int port = Portcullis.getPort(dir);
```

**Elixir:**
```elixir
port = Portcullis.get_port()
```

**PHP:**
```php
$port = \Portcullis\Portcullis::getPort();
```

### The algorithm (if you want to inline it)

```
sha1(directory)[0:4] → parseInt(hex, 16) % 7000 + 3000
```

**Bash one-liner:**
```sh
port=$(( 16#$(echo -n "$PWD" | shasum | cut -c1-4) % 7000 + 3000 ))
```

See [SPEC.md](SPEC.md) for the full specification and test vectors.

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
