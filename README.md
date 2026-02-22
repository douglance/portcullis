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
portcullis           # show current port and status
portcullis pin 4000  # pin this directory to port 4000
portcullis unpin     # remove pin, go back to hash
portcullis off       # disable PORT in this directory
portcullis on        # re-enable PORT in this directory
portcullis help      # show all commands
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

You probably want `.port` in your global gitignore:

```sh
echo .port >> ~/.gitignore
```

## Disable globally

```sh
export PORTCULLIS_DISABLED=1
```

## License

MIT
