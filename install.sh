#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

install_zsh() {
  local plugin="$SCRIPT_DIR/zsh/portcullis.plugin.zsh"

  # Oh My Zsh
  if [[ -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins" ]]; then
    local dest="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/portcullis"
    if [[ ! -d "$dest" ]]; then
      mkdir -p "$dest"
      cp "$plugin" "$dest/"
    fi
    echo "zsh: installed to $dest"
    if ! grep -q 'plugins=.*portcullis' "$HOME/.zshrc" 2>/dev/null; then
      echo "     add 'portcullis' to plugins=(...) in ~/.zshrc"
    fi
  else
    local source_line="source \"$plugin\""
    if ! grep -qF "$source_line" "$HOME/.zshrc" 2>/dev/null; then
      echo "" >> "$HOME/.zshrc"
      echo "# portcullis" >> "$HOME/.zshrc"
      echo "$source_line" >> "$HOME/.zshrc"
    fi
    echo "zsh: added to ~/.zshrc"
  fi
}

install_bash() {
  local plugin="$SCRIPT_DIR/bash/portcullis.bash"
  local rc="$HOME/.bashrc"
  local source_line="source \"$plugin\""

  if ! grep -qF "$source_line" "$rc" 2>/dev/null; then
    echo "" >> "$rc"
    echo "# portcullis" >> "$rc"
    echo "$source_line" >> "$rc"
  fi
  echo "bash: added to ~/.bashrc"
}

install_fish() {
  local plugin="$SCRIPT_DIR/fish/portcullis.fish"
  local dest="$HOME/.config/fish/conf.d/portcullis.fish"

  mkdir -p "$(dirname "$dest")"
  if [[ -L "$dest" || -f "$dest" ]]; then
    rm "$dest"
  fi
  ln -s "$plugin" "$dest"
  echo "fish: linked to $dest"
}

# Detect current shell and install for it
CURRENT_SHELL="$(basename "$SHELL")"

case "$CURRENT_SHELL" in
  zsh)  install_zsh ;;
  bash) install_bash ;;
  fish) install_fish ;;
  *)
    echo "Unknown shell: $CURRENT_SHELL"
    echo "Installing for all shells..."
    install_zsh
    install_bash
    install_fish
    ;;
esac

echo ""
echo "Restart your shell to activate."
