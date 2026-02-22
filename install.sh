#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_FILE="$SCRIPT_DIR/portcullis.plugin.zsh"

if [[ ! -f "$PLUGIN_FILE" ]]; then
  echo "Error: portcullis.plugin.zsh not found in $SCRIPT_DIR" >&2
  exit 1
fi

# Oh My Zsh installation
if [[ -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins" ]]; then
  DEST="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/portcullis"

  if [[ -d "$DEST" ]]; then
    echo "Already installed at $DEST"
  else
    mkdir -p "$DEST"
    cp "$PLUGIN_FILE" "$DEST/"
    echo "Installed to $DEST"
  fi

  if grep -q 'plugins=.*portcullis' "$HOME/.zshrc" 2>/dev/null; then
    echo "Already in plugins list"
  else
    echo ""
    echo "Add 'portcullis' to your plugins in ~/.zshrc:"
    echo "  plugins=(... portcullis)"
  fi

# Standalone installation
else
  SOURCE_LINE="source \"$PLUGIN_FILE\""

  if grep -qF "$SOURCE_LINE" "$HOME/.zshrc" 2>/dev/null; then
    echo "Already installed in ~/.zshrc"
  else
    echo "" >> "$HOME/.zshrc"
    echo "# portcullis - deterministic PORT from CWD" >> "$HOME/.zshrc"
    echo "$SOURCE_LINE" >> "$HOME/.zshrc"
    echo "Installed. Added source line to ~/.zshrc"
  fi
fi

echo ""
echo "Restart your shell or run: source ~/.zshrc"
