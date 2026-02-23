#!/usr/bin/env bats

load helpers

@test "all env vars set when PORT is set" {
  _portcullis_export_port 5555
  [ "$PORT" -eq 5555 ]
  [ "$FLASK_RUN_PORT" -eq 5555 ]
  [ "$UVICORN_PORT" -eq 5555 ]
  [ "$STREAMLIT_SERVER_PORT" -eq 5555 ]
  [ "$SERVER_PORT" -eq 5555 ]
  [ "$QUARKUS_HTTP_PORT" -eq 5555 ]
  [ "$MICRONAUT_SERVER_PORT" -eq 5555 ]
  [ "$ROCKET_PORT" -eq 5555 ]
  [ "$ASPNETCORE_HTTP_PORTS" -eq 5555 ]
  [ "$ASPNETCORE_URLS" = "http://localhost:5555" ]
  [ "$BUN_PORT" -eq 5555 ]
}

@test "all env vars unset when disabled" {
  cd "$TEST_TMPDIR"
  _portcullis_export_port 5555
  echo "off" > .port
  _portcullis_set_port
  [ -z "$PORT" ]
  [ -z "$FLASK_RUN_PORT" ]
  [ -z "$UVICORN_PORT" ]
  [ -z "$STREAMLIT_SERVER_PORT" ]
  [ -z "$SERVER_PORT" ]
  [ -z "$QUARKUS_HTTP_PORT" ]
  [ -z "$MICRONAUT_SERVER_PORT" ]
  [ -z "$ROCKET_PORT" ]
  [ -z "$ASPNETCORE_HTTP_PORTS" ]
  [ -z "$ASPNETCORE_URLS" ]
  [ -z "$BUN_PORT" ]
}
