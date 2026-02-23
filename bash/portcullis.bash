# portcullis - deterministic PORT from your working directory
# https://github.com/douglance/portcullis
# Bash version — source from .bashrc:
#   source ~/.portcullis/portcullis.bash

# Global disable: export PORTCULLIS_DISABLED=1 or PORTCULLIS=0
if [[ "$PORTCULLIS_DISABLED" == "1" || "$PORTCULLIS" == "0" ]]; then
  unset PORT
  return 0 2>/dev/null || true
fi

# Resolve hash command once at load time
if command -v shasum &>/dev/null; then
  _PORTCULLIS_HASH_CMD="shasum"
elif command -v sha1sum &>/dev/null; then
  _PORTCULLIS_HASH_CMD="sha1sum"
else
  echo "portcullis: shasum or sha1sum required" >&2
  return 1 2>/dev/null || true
fi

# Port range (configurable via PORTCULLIS_MIN / PORTCULLIS_MAX)
: ${PORTCULLIS_MIN:=3000}
: ${PORTCULLIS_MAX:=9999}

_portcullis_compute_port() {
  local hash=$(echo -n "$1" | $_PORTCULLIS_HASH_CMD | cut -c1-4)
  local range=$(( PORTCULLIS_MAX - PORTCULLIS_MIN + 1 ))
  echo $(( 16#$hash % range + PORTCULLIS_MIN ))
}

_portcullis_port_in_use() {
  lsof -iTCP:"$1" -sTCP:LISTEN -t &>/dev/null
}

_portcullis_find_open_port() {
  local port=$1
  local attempts=0
  while _portcullis_port_in_use "$port" && (( attempts < 20 )); do
    port=$(( port + 1 ))
    (( port > PORTCULLIS_MAX )) && port=$PORTCULLIS_MIN
    (( attempts++ ))
  done
  echo $port
}

# Set PORT and all framework-specific env var aliases
_portcullis_export_port() {
  local p=$1
  export PORT=$p

  # Python
  export FLASK_RUN_PORT=$p
  export UVICORN_PORT=$p
  export STREAMLIT_SERVER_PORT=$p

  # Java / JVM
  export SERVER_PORT=$p                    # Spring Boot
  export QUARKUS_HTTP_PORT=$p              # Quarkus
  export MICRONAUT_SERVER_PORT=$p          # Micronaut

  # Rust
  export ROCKET_PORT=$p                    # Rocket

  # PHP
  export SERVER_PORT=$p                    # Laravel (same as Spring Boot)

  # .NET
  export ASPNETCORE_HTTP_PORTS=$p          # ASP.NET Core (.NET 8+)
  export ASPNETCORE_URLS="http://localhost:$p"  # ASP.NET Core (older)

  # Bun native server
  export BUN_PORT=$p
}

_portcullis_set_port() {
  # Per-directory disable check
  if [[ -f ".port" ]]; then
    local val=$(tr -d '[:space:]' < .port)
    if [[ "$val" == "off" ]]; then
      unset PORT FLASK_RUN_PORT UVICORN_PORT STREAMLIT_SERVER_PORT \
            SERVER_PORT QUARKUS_HTTP_PORT MICRONAUT_SERVER_PORT \
            ROCKET_PORT ASPNETCORE_HTTP_PORTS ASPNETCORE_URLS BUN_PORT
      _PORTCULLIS_SOURCE="disabled"
      return
    elif [[ "$val" =~ ^[0-9]+$ ]] && (( val >= 1024 && val <= 65535 )); then
      _portcullis_export_port $val
      _PORTCULLIS_SOURCE="pinned"
      return
    elif [[ -n "$val" ]]; then
      echo "portcullis: invalid .port value '$val' (use a number 1024-65535 or 'off')" >&2
    fi
  fi

  _portcullis_export_port $(_portcullis_compute_port "$PWD")
  _PORTCULLIS_SOURCE="hash"
}

# --- cd/pushd/popd wrappers (bash has no chpwd hook) ---

cd() { builtin cd "$@" && _portcullis_set_port; }
pushd() { builtin pushd "$@" && _portcullis_set_port; }
popd() { builtin popd "$@" && _portcullis_set_port; }

# --- JS framework detection (for pnpm/npm/yarn/bun wrapper) ---

_portcullis_detect_framework() {
  local script_name="$1"
  [[ ! -f "package.json" ]] && return

  local line
  line=$(grep -E "\"$script_name\"" package.json 2>/dev/null | head -1)
  [[ -z "$line" ]] && return

  case "$line" in
    *vite*)           echo "vite" ;;
    *astro*)          echo "astro" ;;
    *"ng "*)          echo "ng" ;;
    *react-router*)   echo "react-router" ;;
  esac
}

_portcullis_port_flags() {
  case "$1" in
    vite)           echo "--port $PORT --strictPort" ;;
    astro)          echo "--port $PORT" ;;
    ng)             echo "--port $PORT" ;;
    react-router)   echo "--port $PORT" ;;
  esac
}

# Wrap npm/pnpm/yarn/bun to inject --port for JS frameworks that ignore PORT
for _pcls_runner in npm pnpm yarn bun; do
  if command -v "$_pcls_runner" &>/dev/null; then
    eval "
      _portcullis_orig_${_pcls_runner}=\"\$(command -v $_pcls_runner)\"
      ${_pcls_runner}() {
        if [[ -n \"\$PORT\" && \"\$1\" =~ ^(run|dev|start)$ ]]; then
          local subcmd=\"\$1\"
          local script_name
          if [[ \"\$subcmd\" == \"run\" ]]; then
            script_name=\"\$2\"
          else
            script_name=\"\$subcmd\"
          fi
          if [[ -n \"\$script_name\" ]]; then
            local fw=\$(_portcullis_detect_framework \"\$script_name\")
            if [[ -n \"\$fw\" ]]; then
              local flags=\$(_portcullis_port_flags \"\$fw\")
              if [[ -n \"\$flags\" ]]; then
                command \$_portcullis_orig_${_pcls_runner} \"\$@\" \$flags
                return
              fi
            fi
          fi
        fi
        command \$_portcullis_orig_${_pcls_runner} \"\$@\"
      }
    "
  fi
done
unset _pcls_runner

# --- Non-JS command wrappers (for tools that only accept CLI flags) ---

# Django: python manage.py runserver [addr:port]
# We wrap `python` and `python3` to detect `manage.py runserver`
for _pcls_py in python python3; do
  if command -v "$_pcls_py" &>/dev/null; then
    eval "
      _portcullis_orig_${_pcls_py}=\"\$(command -v $_pcls_py)\"
      ${_pcls_py}() {
        if [[ -n \"\$PORT\" && \"\$1\" == *manage.py && \"\$2\" == \"runserver\" ]]; then
          # Check if user already specified an address/port arg
          local has_addr=0
          local arg
          for arg in \"\${@:3}\"; do
            [[ \"\$arg\" =~ ^[0-9] || \"\$arg\" =~ : ]] && has_addr=1
          done
          if (( ! has_addr )); then
            command \$_portcullis_orig_${_pcls_py} \"\$@\" \"0.0.0.0:\$PORT\"
            return
          fi
        fi
        command \$_portcullis_orig_${_pcls_py} \"\$@\"
      }
    "
  fi
done
unset _pcls_py

# Deno: deno serve --port
if command -v deno &>/dev/null; then
  _portcullis_orig_deno="$(command -v deno)"
  deno() {
    if [[ -n "$PORT" && "$1" == "serve" && ! " ${*} " == *" --port "* && ! " ${*} " == *"--port="* ]]; then
      command $_portcullis_orig_deno serve --port "$PORT" "${@:2}"
      return
    fi
    command $_portcullis_orig_deno "$@"
  }
fi

# dotnet: dotnet run --urls http://localhost:PORT
if command -v dotnet &>/dev/null; then
  _portcullis_orig_dotnet="$(command -v dotnet)"
  dotnet() {
    if [[ -n "$PORT" && "$1" == "run" && "$*" != *"--urls"* ]]; then
      command $_portcullis_orig_dotnet "$@" --urls "http://localhost:$PORT"
      return
    fi
    command $_portcullis_orig_dotnet "$@"
  }
fi

# --- CLI ---

portcullis() {
  local cmd="${1:-status}"

  case "$cmd" in
    pin)
      local port="$2"
      if [[ -z "$port" ]]; then
        echo "Usage: portcullis pin <port>" >&2
        return 1
      fi
      if ! [[ "$port" =~ ^[0-9]+$ ]] || (( port < 1024 || port > 65535 )); then
        echo "Port must be a number between 1024 and 65535" >&2
        return 1
      fi
      echo "$port" > .port
      _portcullis_set_port
      echo "Pinned PORT=$PORT in $(pwd)"
      ;;

    unpin)
      if [[ -f ".port" ]]; then
        local val=$(tr -d '[:space:]' < .port)
        if [[ "$val" == "off" ]]; then
          echo "This directory is disabled, not pinned. Use 'portcullis on' instead." >&2
          return 1
        fi
        rm .port
        _portcullis_set_port
        echo "Unpinned. PORT=$PORT (from hash)"
      else
        echo "No .port file in this directory"
      fi
      ;;

    off)
      echo "off" > .port
      _portcullis_set_port
      echo "PORT disabled in $(pwd)"
      ;;

    on)
      if [[ -f ".port" ]]; then
        local val=$(tr -d '[:space:]' < .port)
        if [[ "$val" == "off" ]]; then
          rm .port
          _portcullis_set_port
          echo "PORT re-enabled. PORT=$PORT (from hash)"
        else
          echo "Directory has a pinned port ($val), not disabled. Use 'portcullis unpin' to remove." >&2
        fi
      else
        echo "PORT is already enabled here"
      fi
      ;;

    port)
      # Compute port for any directory (defaults to CWD)
      local dir="${2:-$PWD}"
      [[ "$dir" != /* ]] && dir="$PWD/$dir"
      # Check for .port file in target directory
      if [[ -f "$dir/.port" ]]; then
        local val=$(tr -d '[:space:]' < "$dir/.port")
        if [[ "$val" == "off" ]]; then
          return 1
        elif [[ "$val" =~ ^[0-9]+$ ]] && (( val >= 1024 && val <= 65535 )); then
          echo $val
          return
        fi
      fi
      _portcullis_compute_port "$dir"
      ;;

    status)
      echo "directory : $PWD"
      if [[ "$_PORTCULLIS_SOURCE" == "disabled" ]]; then
        echo "port      : (disabled via .port)"
      else
        echo "port      : $PORT"
        echo "source    : $_PORTCULLIS_SOURCE"
        if _portcullis_port_in_use "$PORT"; then
          local next=$(_portcullis_find_open_port "$PORT")
          echo "in use    : YES (next available: $next)"
        else
          echo "in use    : no"
        fi
      fi
      ;;

    doctor)
      local pass='\033[32m' warn='\033[33m' fail='\033[31m' info='\033[34m' reset='\033[0m'

      # 1. Hash command
      if command -v shasum &>/dev/null; then
        echo -e "${pass}[PASS]${reset} shasum found ($(command -v shasum))"
      elif command -v sha1sum &>/dev/null; then
        echo -e "${pass}[PASS]${reset} sha1sum found ($(command -v sha1sum))"
      else
        echo -e "${fail}[FAIL]${reset} shasum/sha1sum not found"
      fi

      # 2. lsof
      if command -v lsof &>/dev/null; then
        echo -e "${pass}[PASS]${reset} lsof found ($(command -v lsof))"
      else
        echo -e "${warn}[WARN]${reset} lsof not found — port-in-use detection unavailable"
      fi

      # 3. Plugin loaded
      if declare -f _portcullis_compute_port &>/dev/null; then
        echo -e "${pass}[PASS]${reset} Shell plugin loaded"
      else
        echo -e "${fail}[FAIL]${reset} Shell plugin not loaded"
      fi

      # 4. PORT set
      if [[ -n "$PORT" ]]; then
        echo -e "${pass}[PASS]${reset} PORT=$PORT"
      else
        echo -e "${warn}[WARN]${reset} PORT is not set"
      fi

      # 5. Test vector
      local test_port=$(_portcullis_compute_port "/tmp")
      if [[ "$test_port" == "3897" ]]; then
        echo -e "${pass}[PASS]${reset} Test vector: port(\"/tmp\") = 3897"
      else
        echo -e "${fail}[FAIL]${reset} Test vector: port(\"/tmp\") = $test_port (expected 3897)"
      fi

      # 6. .port in global gitignore
      local excludes_file
      excludes_file=$(git config --global core.excludesfile 2>/dev/null)
      if [[ -n "$excludes_file" ]] && grep -q '\.port' "$excludes_file" 2>/dev/null; then
        echo -e "${pass}[PASS]${reset} .port in global gitignore ($excludes_file)"
      else
        echo -e "${warn}[WARN]${reset} .port not in global gitignore — run install.sh to set up"
      fi

      # 7. Source line in shell RC
      if grep -q 'portcullis' ~/.bashrc 2>/dev/null; then
        echo -e "${pass}[PASS]${reset} Source line found in ~/.bashrc"
      else
        echo -e "${fail}[FAIL]${reset} Source line not found in ~/.bashrc"
      fi

      # 8. .env/.envrc PORT conflict
      local conflict=0
      [[ -f .env ]] && grep -q '^PORT=' .env 2>/dev/null && conflict=1
      [[ -f .envrc ]] && grep -q '^PORT=' .envrc 2>/dev/null && conflict=1
      if (( conflict )); then
        echo -e "${warn}[WARN]${reset} .env/.envrc contains PORT= (may conflict)"
      else
        echo -e "${pass}[PASS]${reset} No PORT conflict in .env/.envrc"
      fi

      # 9. Install directory
      local install_dir
      install_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
      echo -e "${info}[INFO]${reset} Install directory: $install_dir"

      # 10. Version
      local version
      version=$(git -C "$install_dir" describe --tags 2>/dev/null || git -C "$install_dir" rev-parse --short HEAD 2>/dev/null || echo "unknown")
      echo -e "${info}[INFO]${reset} Version: $version"
      ;;

    update)
      local install_dir
      install_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
      "$install_dir/update.sh"
      echo "Restart your shell to apply the update."
      ;;

    help)
      cat <<'EOF'
portcullis - deterministic PORT from your working directory

Commands:
  portcullis              Show current port status
  portcullis port [dir]   Compute port for any directory (for scripts)
  portcullis pin N        Pin port N in this directory (.port file)
  portcullis unpin        Remove pinned port
  portcullis off          Disable PORT in this directory
  portcullis on           Re-enable PORT in this directory
  portcullis status       Show port, source, and whether it's in use
  portcullis doctor       Run diagnostic checks
  portcullis update       Update portcullis to latest version
  portcullis help         Show this help

Config:
  PORTCULLIS_DISABLED=1   Disable globally
  PORTCULLIS=0            Disable globally (alt)
  PORTCULLIS_MIN=3000     Lower bound of port range (default: 3000)
  PORTCULLIS_MAX=9999     Upper bound of port range (default: 9999)
  .port file              Per-directory: a port number, or "off"

Supported frameworks (all automatic, no config needed):
  Reads PORT natively:  Next.js, Nuxt, Remix, Express, Fastify,
                        SvelteKit, Rails, Puma, Phoenix, Gin,
                        Gunicorn, Bun
  Via env var aliases:  Flask, Uvicorn, Streamlit, Spring Boot,
                        Quarkus, Micronaut, Rocket, Laravel,
                        ASP.NET Core
  Via flag injection:   Vite, Astro, Angular, React Router,
                        Django, Deno, .NET CLI
EOF
      ;;

    *)
      echo "Unknown command: $cmd (try 'portcullis help')" >&2
      return 1
      ;;
  esac
}

# Set initial port (no hook registration needed — cd/pushd/popd are overridden above)
_portcullis_set_port
