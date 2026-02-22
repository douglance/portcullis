# portcullis - deterministic PORT from your working directory
# https://github.com/douglance/portcullis

# Global disable: export PORTCULLIS_DISABLED=1
if [[ "$PORTCULLIS_DISABLED" == "1" ]]; then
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

_portcullis_compute_port() {
  local hash=$(echo -n "$1" | $_PORTCULLIS_HASH_CMD | cut -c1-4)
  echo $((16#$hash % 7000 + 3000))
}

_portcullis_set_port() {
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

_portcullis_check_port() {
  lsof -iTCP:"$1" -sTCP:LISTEN -t &>/dev/null
}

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
        if _portcullis_check_port "$PORT"; then
          echo "in use    : YES (something is listening)"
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
  .port file              Per-directory: a port number, or "off"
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
