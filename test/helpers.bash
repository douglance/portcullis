#!/usr/bin/env bash

# Resolve project root relative to this file
PORTCULLIS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

setup() {
  # Save original state
  _ORIG_PWD="$PWD"
  _ORIG_PORT="$PORT"
  _ORIG_MIN="$PORTCULLIS_MIN"
  _ORIG_MAX="$PORTCULLIS_MAX"
  _ORIG_DISABLED="$PORTCULLIS_DISABLED"
  _ORIG_PORTCULLIS="$PORTCULLIS"

  # Create temp dir for test isolation
  TEST_TMPDIR="$(mktemp -d)"

  # Unset portcullis state
  unset PORT PORTCULLIS_DISABLED PORTCULLIS
  unset FLASK_RUN_PORT UVICORN_PORT STREAMLIT_SERVER_PORT
  unset SERVER_PORT QUARKUS_HTTP_PORT MICRONAUT_SERVER_PORT
  unset ROCKET_PORT ASPNETCORE_HTTP_PORTS ASPNETCORE_URLS BUN_PORT

  # Set defaults
  export PORTCULLIS_MIN=3000
  export PORTCULLIS_MAX=9999

  # Source the plugin
  source "$PORTCULLIS_ROOT/bash/portcullis.bash"
}

teardown() {
  # Clean temp dir
  rm -rf "$TEST_TMPDIR"

  # Restore original state
  builtin cd "$_ORIG_PWD" 2>/dev/null || true
  export PORT="$_ORIG_PORT"
  export PORTCULLIS_MIN="$_ORIG_MIN"
  export PORTCULLIS_MAX="$_ORIG_MAX"
  export PORTCULLIS_DISABLED="$_ORIG_DISABLED"
  export PORTCULLIS="$_ORIG_PORTCULLIS"
}
