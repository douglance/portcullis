# portcullis

Deterministic `PORT` environment variable based on your working directory. Every folder gets a consistent port — no config needed.

Next.js, Vite, Express, and most dev servers read `PORT` automatically. Just `cd` into your project and run `pnpm dev`.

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

## Commands

```sh
portcullis              # show current port and status
portcullis pin 4000     # pin this directory to port 4000
portcullis unpin        # remove pin, go back to hash
portcullis off          # disable PORT in this directory
portcullis on           # re-enable PORT in this directory
portcullis run <cmd>    # run command with framework-aware port injection
portcullis help         # show all commands
```

## Framework support

Most frameworks read the `PORT` environment variable natively — just `pnpm dev` and it works:

| Framework | Works automatically |
|-----------|-------------------|
| Next.js   | Yes |
| Nuxt      | Yes |
| Remix     | Yes |
| Express   | Yes |
| Fastify   | Yes |
| SvelteKit | Yes |

Some frameworks ignore `PORT` and need CLI flags. Use `portcullis run` for these:

```sh
portcullis run vite dev           # injects --port --strictPort --host
portcullis run astro dev          # injects --port --host
portcullis run ng serve           # injects --port --host
portcullis run react-router dev   # injects --port --host
```

## Port collisions

If your assigned port is already in use, `portcullis status` tells you and suggests the next available port:

```
$ portcullis status
directory : /Users/you/projects/api
port      : 4821
source    : hash
in use    : YES (next available: 4822)
```

When using `portcullis run`, it automatically finds the next open port:

```
$ portcullis run next dev
portcullis: port 4821 in use, using 4822
```

## Per-directory config

Portcullis reads a `.port` file in the current directory:

- A number (1024-65535) pins that port
- `off` disables PORT in that directory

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
# either works
export PORTCULLIS_DISABLED=1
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
