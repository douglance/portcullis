# portcullis - deterministic PORT from your working directory
# https://github.com/douglance/portcullis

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

_portcullis_set_port() {
  # Per-directory disable check
  if [[ -f ".port" ]]; then
    local val=$(tr -d '[:space:]' < .port)
    if [[ "$val" == "off" ]]; then
      unset PORT
      _PORTCULLIS_SOURCE="disabled"
      return
    elif [[ "$val" =~ ^[0-9]+$ ]] && (( val >= 1024 && val <= 65535 )); then
      export PORT=$val
      _PORTCULLIS_SOURCE="pinned"
      return
    elif [[ -n "$val" ]]; then
      echo "portcullis: invalid .port value '$val' (use a number 1024-65535 or 'off')" >&2
    fi
  fi

  export PORT=$(_portcullis_compute_port "$PWD")
  _PORTCULLIS_SOURCE="hash"
}

# Detect which framework a package.json script resolves to
# Returns: vite, astro, ng, react-router, or empty (reads PORT natively)
_portcullis_detect_framework() {
  local script_name="$1"
  [[ ! -f "package.json" ]] && return

  # Extract the script command from package.json
  local line
  line=$(grep -E "\"$script_name\"" package.json 2>/dev/null | head -1)
  [[ -z "$line" ]] && return

  # Check what binary the script invokes
  case "$line" in
    *vite*)           echo "vite" ;;
    *astro*)          echo "astro" ;;
    *"ng "*)          echo "ng" ;;
    *react-router*)   echo "react-router" ;;
  esac
}

# Get the port flags needed for a framework
_portcullis_port_flags() {
  case "$1" in
    vite)           echo "--port $PORT --strictPort" ;;
    astro)          echo "--port $PORT" ;;
    ng)             echo "--port $PORT" ;;
    react-router)   echo "--port $PORT" ;;
  esac
}

# Wrap npm/pnpm/yarn/bun to inject --port for frameworks that ignore PORT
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
                command \$_portcullis_orig_${_pcls_runner} \"\$@\" \${=flags}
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

    help)
      cat <<'EOF'
portcullis - deterministic PORT from your working directory

Commands:
  portcullis          Show current port status
  portcullis pin N    Pin port N in this directory (.port file)
  portcullis unpin    Remove pinned port
  portcullis off      Disable PORT in this directory
  portcullis on       Re-enable PORT in this directory
  portcullis status   Show port, source, and whether it's in use
  portcullis help     Show this help

Config:
  PORTCULLIS_DISABLED=1   Disable globally
  PORTCULLIS=0            Disable globally (alt)
  PORTCULLIS_MIN=3000     Lower bound of port range (default: 3000)
  PORTCULLIS_MAX=9999     Upper bound of port range (default: 9999)
  .port file              Per-directory: a port number, or "off"

Frameworks that ignore PORT (Vite, Astro, Angular, React Router) get
--port flags injected automatically when you use pnpm/npm/yarn/bun.
No config needed — just `pnpm dev`.
EOF
      ;;

    *)
      echo "Unknown command: $cmd (try 'portcullis help')" >&2
      return 1
      ;;
  esac
}

# Register hook and set initial port
autoload -Uz add-zsh-hook
add-zsh-hook chpwd _portcullis_set_port
_portcullis_set_port
