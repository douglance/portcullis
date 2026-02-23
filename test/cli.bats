#!/usr/bin/env bats

load helpers

@test "portcullis status shows directory" {
  run portcullis status
  [ "$status" -eq 0 ]
  [[ "$output" == *"directory"* ]]
  [[ "$output" == *"port"* ]]
}

@test "portcullis port /tmp returns 3897" {
  run portcullis port /tmp
  [ "$status" -eq 0 ]
  [ "$output" = "3897" ]
}

@test "portcullis pin creates .port file" {
  cd "$TEST_TMPDIR"
  portcullis pin 8080
  [ -f .port ]
  [ "$(cat .port)" = "8080" ]
  [ "$PORT" -eq 8080 ]
}

@test "portcullis pin rejects invalid port" {
  cd "$TEST_TMPDIR"
  run portcullis pin 999
  [ "$status" -eq 1 ]
}

@test "portcullis pin rejects missing argument" {
  run portcullis pin
  [ "$status" -eq 1 ]
}

@test "portcullis unpin removes .port file" {
  cd "$TEST_TMPDIR"
  echo "8080" > .port
  _portcullis_set_port
  run portcullis unpin
  [ "$status" -eq 0 ]
  [ ! -f .port ]
}

@test "portcullis off creates .port with off" {
  cd "$TEST_TMPDIR"
  run portcullis off
  [ "$status" -eq 0 ]
  [ "$(cat .port)" = "off" ]
}

@test "portcullis on removes off .port" {
  cd "$TEST_TMPDIR"
  echo "off" > .port
  _portcullis_set_port
  portcullis on
  [ ! -f .port ]
  [ -n "$PORT" ]
}

@test "portcullis help shows help" {
  run portcullis help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commands:"* ]]
  [[ "$output" == *"portcullis pin"* ]]
}

@test "portcullis unknown command fails" {
  run portcullis foobar
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unknown command"* ]]
}
