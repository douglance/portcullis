#!/usr/bin/env bats

setup() {
  if ! command -v fish &>/dev/null; then
    skip "fish not installed"
  fi
  PORTCULLIS_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
}

@test "fish: hash /tmp -> 3897" {
  result=$(fish -c "source '$PORTCULLIS_ROOT/fish/portcullis.fish'; _portcullis_compute_port /tmp")
  [ "$result" = "3897" ]
}

@test "fish: hash /app -> 6125" {
  result=$(fish -c "source '$PORTCULLIS_ROOT/fish/portcullis.fish'; _portcullis_compute_port /app")
  [ "$result" = "6125" ]
}

@test "fish: hash /workspace/backend -> 3097" {
  result=$(fish -c "source '$PORTCULLIS_ROOT/fish/portcullis.fish'; _portcullis_compute_port /workspace/backend")
  [ "$result" = "3097" ]
}

@test "fish: PORT is set after source" {
  result=$(fish -c "source '$PORTCULLIS_ROOT/fish/portcullis.fish'; echo \$PORT")
  [ -n "$result" ]
}

@test "fish: portcullis help works" {
  run fish -c "source '$PORTCULLIS_ROOT/fish/portcullis.fish'; portcullis help"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commands:"* ]]
}
