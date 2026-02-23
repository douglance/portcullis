#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# Verify this is a git repo
if ! git rev-parse --git-dir &>/dev/null; then
  echo "Error: portcullis directory is not a git repo" >&2
  exit 1
fi

# Check for local changes
if ! git diff --quiet HEAD 2>/dev/null; then
  echo "Error: you have local changes. Commit or stash them first." >&2
  exit 1
fi

OLD_VERSION=$(git describe --tags 2>/dev/null || git rev-parse --short HEAD)

git fetch origin
git pull --ff-only origin main

NEW_VERSION=$(git describe --tags 2>/dev/null || git rev-parse --short HEAD)

if [[ "$OLD_VERSION" == "$NEW_VERSION" ]]; then
  echo "Already up to date ($NEW_VERSION)"
else
  echo "Updated: $OLD_VERSION → $NEW_VERSION"
fi
