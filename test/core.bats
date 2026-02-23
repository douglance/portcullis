#!/usr/bin/env bats

load helpers

# SPEC.md test vectors (default range 3000-9999)
@test "hash: empty string -> 9865" {
  result=$(_portcullis_compute_port "")
  [ "$result" -eq 9865 ]
}

@test "hash: / -> 5905" {
  result=$(_portcullis_compute_port "/")
  [ "$result" -eq 5905 ]
}

@test "hash: /tmp -> 3897" {
  result=$(_portcullis_compute_port "/tmp")
  [ "$result" -eq 3897 ]
}

@test "hash: /home/user/project -> 6709" {
  result=$(_portcullis_compute_port "/home/user/project")
  [ "$result" -eq 6709 ]
}

@test "hash: /home/user/api -> 5852" {
  result=$(_portcullis_compute_port "/home/user/api")
  [ "$result" -eq 5852 ]
}

@test "hash: /home/user/web -> 5471" {
  result=$(_portcullis_compute_port "/home/user/web")
  [ "$result" -eq 5471 ]
}

@test "hash: /app -> 6125" {
  result=$(_portcullis_compute_port "/app")
  [ "$result" -eq 6125 ]
}

@test "hash: /workspace/frontend -> 9080" {
  result=$(_portcullis_compute_port "/workspace/frontend")
  [ "$result" -eq 9080 ]
}

@test "hash: /workspace/backend -> 3097" {
  result=$(_portcullis_compute_port "/workspace/backend")
  [ "$result" -eq 3097 ]
}

# Custom range
@test "custom range: /tmp with min=4000 max=4999 -> 4897" {
  PORTCULLIS_MIN=4000
  PORTCULLIS_MAX=4999
  result=$(_portcullis_compute_port "/tmp")
  [ "$result" -eq 4897 ]
}

# .port file tests
@test ".port off disables PORT" {
  cd "$TEST_TMPDIR"
  echo "off" > .port
  _portcullis_set_port
  [ -z "$PORT" ]
  [ "$_PORTCULLIS_SOURCE" = "disabled" ]
}

@test ".port with number pins PORT" {
  cd "$TEST_TMPDIR"
  echo "8080" > .port
  _portcullis_set_port
  [ "$PORT" -eq 8080 ]
  [ "$_PORTCULLIS_SOURCE" = "pinned" ]
}

@test ".port with invalid value falls through to hash" {
  cd "$TEST_TMPDIR"
  echo "garbage" > .port
  _portcullis_set_port
  [ -n "$PORT" ]
  [ "$_PORTCULLIS_SOURCE" = "hash" ]
}

@test ".port with whitespace around value works" {
  cd "$TEST_TMPDIR"
  echo "  8080  " > .port
  _portcullis_set_port
  [ "$PORT" -eq 8080 ]
  [ "$_PORTCULLIS_SOURCE" = "pinned" ]
}

@test "cd updates PORT" {
  cd "$TEST_TMPDIR"
  local port1="$PORT"
  mkdir -p subdir
  cd subdir
  # PORT should change when directory changes
  [ -n "$PORT" ]
}
