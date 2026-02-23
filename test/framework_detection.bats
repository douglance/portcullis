#!/usr/bin/env bats

load helpers

@test "detect vite framework" {
  cd "$TEST_TMPDIR"
  cat > package.json << 'PKGJSON'
{
  "scripts": {
    "dev": "vite dev"
  }
}
PKGJSON
  result=$(_portcullis_detect_framework "dev")
  [ "$result" = "vite" ]
}

@test "detect astro framework" {
  cd "$TEST_TMPDIR"
  cat > package.json << 'PKGJSON'
{
  "scripts": {
    "dev": "astro dev"
  }
}
PKGJSON
  result=$(_portcullis_detect_framework "dev")
  [ "$result" = "astro" ]
}

@test "detect angular framework" {
  cd "$TEST_TMPDIR"
  cat > package.json << 'PKGJSON'
{
  "scripts": {
    "start": "ng serve"
  }
}
PKGJSON
  result=$(_portcullis_detect_framework "start")
  [ "$result" = "ng" ]
}

@test "detect react-router framework" {
  cd "$TEST_TMPDIR"
  cat > package.json << 'PKGJSON'
{
  "scripts": {
    "dev": "react-router dev"
  }
}
PKGJSON
  result=$(_portcullis_detect_framework "dev")
  [ "$result" = "react-router" ]
}

@test "no detection without matching framework" {
  cd "$TEST_TMPDIR"
  cat > package.json << 'PKGJSON'
{
  "scripts": {
    "dev": "node server.js"
  }
}
PKGJSON
  result=$(_portcullis_detect_framework "dev")
  [ -z "$result" ]
}

@test "no detection without package.json" {
  cd "$TEST_TMPDIR"
  result=$(_portcullis_detect_framework "dev")
  [ -z "$result" ]
}

@test "port flags for vite" {
  PORT=5555
  result=$(_portcullis_port_flags "vite")
  [ "$result" = "--port 5555 --strictPort" ]
}

@test "port flags for astro" {
  PORT=5555
  result=$(_portcullis_port_flags "astro")
  [ "$result" = "--port 5555" ]
}

@test "port flags for angular" {
  PORT=5555
  result=$(_portcullis_port_flags "ng")
  [ "$result" = "--port 5555" ]
}

@test "port flags for react-router" {
  PORT=5555
  result=$(_portcullis_port_flags "react-router")
  [ "$result" = "--port 5555" ]
}
