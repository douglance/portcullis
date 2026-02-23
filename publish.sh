#!/bin/bash
set -e

# portcullis - publish all packages to their registries
#
# Auth required (set before running):
#   NPM_TOKEN        → npm (npmjs.com)
#   PYPI_TOKEN        → PyPI (pypi.org)
#   CARGO_REGISTRY_TOKEN → crates.io
#   GEM_HOST_API_KEY  → RubyGems (rubygems.org)
#   HEX_API_KEY       → Hex (hex.pm)
#   NUGET_API_KEY     → NuGet (nuget.org)
#
# No token needed:
#   Go  → auto-indexed from git tag
#   PHP → auto-indexed from GitHub on Packagist
#   Java → requires Sonatype/Maven Central setup (see below)

VERSION="${1:-1.0.0}"
ROOT="$(cd "$(dirname "$0")" && pwd)"

red()   { echo -e "\033[31m$1\033[0m"; }
green() { echo -e "\033[32m$1\033[0m"; }
dim()   { echo -e "\033[90m$1\033[0m"; }

publish_js() {
  cd "$ROOT/js"
  if [[ -z "$NPM_TOKEN" ]]; then
    dim "js: skipped (no NPM_TOKEN)"
    return
  fi
  echo "//registry.npmjs.org/:_authToken=${NPM_TOKEN}" > .npmrc
  npm publish --access public 2>&1 && green "js: published" || red "js: failed"
  rm -f .npmrc
}

publish_python() {
  cd "$ROOT/python"
  if [[ -z "$PYPI_TOKEN" ]]; then
    dim "python: skipped (no PYPI_TOKEN)"
    return
  fi
  python3 -m build 2>&1
  python3 -m twine upload dist/* -u __token__ -p "$PYPI_TOKEN" 2>&1 \
    && green "python: published" || red "python: failed"
  rm -rf dist build *.egg-info
}

publish_rust() {
  cd "$ROOT/rust"
  if [[ -z "$CARGO_REGISTRY_TOKEN" ]]; then
    dim "rust: skipped (no CARGO_REGISTRY_TOKEN)"
    return
  fi
  cargo publish 2>&1 && green "rust: published" || red "rust: failed"
}

publish_ruby() {
  cd "$ROOT/ruby"
  if [[ -z "$GEM_HOST_API_KEY" ]]; then
    dim "ruby: skipped (no GEM_HOST_API_KEY)"
    return
  fi
  gem build portcullis.gemspec 2>&1
  gem push portcullis-*.gem 2>&1 && green "ruby: published" || red "ruby: failed"
  rm -f portcullis-*.gem
}

publish_elixir() {
  cd "$ROOT/elixir"
  if [[ -z "$HEX_API_KEY" ]]; then
    dim "elixir: skipped (no HEX_API_KEY)"
    return
  fi
  HEX_API_KEY="$HEX_API_KEY" mix hex.publish --yes 2>&1 \
    && green "elixir: published" || red "elixir: failed"
}

publish_csharp() {
  cd "$ROOT/csharp/src"
  if [[ -z "$NUGET_API_KEY" ]]; then
    dim "csharp: skipped (no NUGET_API_KEY)"
    return
  fi
  dotnet pack -c Release 2>&1
  dotnet nuget push bin/Release/Portcullis.*.nupkg \
    --api-key "$NUGET_API_KEY" \
    --source https://api.nuget.org/v3/index.json 2>&1 \
    && green "csharp: published" || red "csharp: failed"
}

publish_go() {
  # Go modules are auto-indexed when you push a git tag
  cd "$ROOT"
  if git tag | grep -q "^go/v${VERSION}$"; then
    dim "go: tag go/v${VERSION} already exists"
  else
    git tag "go/v${VERSION}"
    git push origin "go/v${VERSION}" 2>&1
    green "go: tagged go/v${VERSION} (pkg.go.dev indexes automatically)"
  fi
}

publish_php() {
  # Packagist auto-indexes from GitHub — just needs repo registered once
  green "php: auto-indexed from GitHub (register at packagist.org/packages/submit)"
}

publish_java() {
  # Maven Central requires Sonatype OSSRH setup + GPG signing
  dim "java: requires manual Sonatype/Maven Central setup"
  dim "  → https://central.sonatype.org/publish/publish-guide/"
}

echo "Publishing portcullis v${VERSION}"
echo "================================="
echo ""

# Tag the release
if ! git tag | grep -q "^v${VERSION}$"; then
  git tag "v${VERSION}"
  git push origin "v${VERSION}" 2>&1
  green "tagged v${VERSION}"
else
  dim "tag v${VERSION} already exists"
fi
echo ""

# Publish all in parallel
publish_js &
publish_python &
publish_rust &
publish_ruby &
publish_elixir &
publish_csharp &
publish_go &
publish_php &
publish_java &

wait
echo ""
echo "Done."
