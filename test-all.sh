#!/bin/bash

# test-all.sh — run all portcullis test suites

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

GREEN='\033[32m'
RED='\033[31m'
YELLOW='\033[33m'
RESET='\033[0m'

PASS=0
FAIL=0
SKIP=0

run_suite() {
  local name="$1"
  local check_cmd="$2"
  local test_cmd="$3"
  local dir="$4"

  if ! command -v "$check_cmd" &>/dev/null; then
    printf "  ${YELLOW}SKIP${RESET}  %s (%s not found)\n" "$name" "$check_cmd"
    (( SKIP++ ))
    return
  fi

  if (cd "$dir" && eval "$test_cmd") >/dev/null 2>&1; then
    printf "  ${GREEN}PASS${RESET}  %s\n" "$name"
    (( PASS++ ))
  else
    printf "  ${RED}FAIL${RESET}  %s\n" "$name"
    echo "    Re-running with output:"
    (cd "$dir" && eval "$test_cmd") 2>&1 | sed 's/^/    /'
    (( FAIL++ ))
  fi
}

echo "Running portcullis test suites..."
echo ""

run_suite "javascript"  "node"    "node portcullis.test.js"               "js"
run_suite "python"      "python3" "python3 -m pytest tests/ -q"           "python"
run_suite "go"          "go"      "go test ./..."                         "go"
run_suite "rust"        "cargo"   "cargo test"                            "rust"
run_suite "ruby"        "ruby"    "ruby -I lib test/test_portcullis.rb"   "ruby"
run_suite "php"         "php"     "php tests/PortcullisTest.php"          "php"
run_suite "elixir"      "mix"     "mix test"                              "elixir"
run_suite "csharp"      "dotnet"  "dotnet test tests/"                    "csharp"
run_suite "java"        "mvn"     "mvn test -q"                           "java"
run_suite "shell"       "bats"    "bats test/"                            "."

echo ""
printf "Results: ${GREEN}%d passed${RESET}, ${RED}%d failed${RESET}, ${YELLOW}%d skipped${RESET}\n" "$PASS" "$FAIL" "$SKIP"

if (( FAIL > 0 )); then
  exit 1
fi
