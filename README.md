# portcullis

Deterministic `PORT` environment variable based on your working directory. Every folder gets a consistent port — no config needed.

Just `cd` into your project and run your dev server. It works.

## Install

### Oh My Zsh

```sh
git clone https://github.com/douglance/portcullis ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/portcullis
```

Add to your plugins in `~/.zshrc`:

```sh
plugins=(... portcullis)
```

### Standalone

```sh
git clone https://github.com/douglance/portcullis ~/.portcullis
echo 'source ~/.portcullis/portcullis.plugin.zsh' >> ~/.zshrc
```

### Script

```sh
git clone https://github.com/douglance/portcullis
cd portcullis && bash install.sh
```

## How it works

On every `cd`, portcullis hashes your working directory path into a port number between 3000 and 9999. The same directory always gets the same port.

```
~/projects/api     → PORT=4821
~/projects/web     → PORT=7293
~/projects/admin   → PORT=3517
```

## Framework support

Portcullis uses three strategies to cover every ecosystem — all transparent, no config:

### Reads `PORT` natively

These just work. Nothing to do.

Next.js, Nuxt, Remix, Express, Fastify, SvelteKit, Rails, Puma, Phoenix, Gin, Gunicorn, Bun

### Via env var aliases

Portcullis sets framework-specific env vars alongside `PORT` on every `cd`:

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
| Bun (native) | `BUN_PORT` |

### Via flag injection

Portcullis wraps `pnpm`, `npm`, `yarn`, `bun`, `python`, `deno`, and `dotnet` to inject `--port` flags for frameworks that don't read any env var:

| Framework | What gets injected |
|-----------|-------------------|
| Vite | `--port $PORT --strictPort` |
| Astro | `--port $PORT` |
| Angular | `--port $PORT` |
| React Router | `--port $PORT` |
| Django | `0.0.0.0:$PORT` appended to `runserver` |
| Deno | `--port $PORT` on `deno serve` |
| .NET CLI | `--urls http://localhost:$PORT` on `dotnet run` |

## Commands

```sh
portcullis              # show current port and status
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
