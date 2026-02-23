#!/bin/bash
set -e

echo "Uninstalling portcullis..."
echo ""

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# --- Remove from ~/.bashrc ---
if [[ -f "$HOME/.bashrc" ]] && grep -q 'portcullis' "$HOME/.bashrc" 2>/dev/null; then
  cp "$HOME/.bashrc" "$HOME/.bashrc.portcullis-backup"
  if [[ "$(uname)" == "Darwin" ]]; then
    sed -i '' '/# portcullis/d;/portcullis\.bash/d' "$HOME/.bashrc"
  else
    sed -i '/# portcullis/d;/portcullis\.bash/d' "$HOME/.bashrc"
  fi
  echo "bash: removed from ~/.bashrc (backup: ~/.bashrc.portcullis-backup)"
else
  echo "bash: not found in ~/.bashrc"
fi

# --- Remove from ~/.zshrc ---
if [[ -f "$HOME/.zshrc" ]] && grep -q 'portcullis\.plugin\.zsh' "$HOME/.zshrc" 2>/dev/null; then
  cp "$HOME/.zshrc" "$HOME/.zshrc.portcullis-backup"
  if [[ "$(uname)" == "Darwin" ]]; then
    sed -i '' '/# portcullis/d;/portcullis\.plugin\.zsh/d' "$HOME/.zshrc"
  else
    sed -i '/# portcullis/d;/portcullis\.plugin\.zsh/d' "$HOME/.zshrc"
  fi
  echo "zsh: removed from ~/.zshrc (backup: ~/.zshrc.portcullis-backup)"
else
  echo "zsh: not found in ~/.zshrc"
fi

# Check if portcullis is in Oh My Zsh plugins=()
if grep -q 'plugins=.*portcullis' "$HOME/.zshrc" 2>/dev/null; then
  echo "zsh: WARNING - 'portcullis' is still in your plugins=() list in ~/.zshrc"
  echo "     Please remove it manually"
fi

# --- Remove Oh My Zsh plugin directory ---
omz_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/portcullis"
if [[ -d "$omz_dir" ]]; then
  rm -rf "$omz_dir"
  echo "zsh: removed Oh My Zsh plugin directory"
  echo "     Remember to remove 'portcullis' from plugins=() in ~/.zshrc"
fi

# --- Remove fish symlink ---
fish_link="$HOME/.config/fish/conf.d/portcullis.fish"
if [[ -L "$fish_link" || -f "$fish_link" ]]; then
  rm "$fish_link"
  echo "fish: removed $fish_link"
else
  echo "fish: no symlink found"
fi

echo ""
echo "Uninstall complete."
echo ""
echo "Note: .port entries in your global gitignore have been left in place (harmless)."
echo "To remove the portcullis directory: rm -rf $SCRIPT_DIR"
echo "Restart your shell to complete the uninstall."
