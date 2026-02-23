#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# --- New helper functions ---

check_prerequisites() {
  local missing=0

  # shasum or sha1sum (critical)
  if command -v shasum &>/dev/null; then
    echo "  shasum found"
  elif command -v sha1sum &>/dev/null; then
    echo "  sha1sum found"
  else
    echo "  ERROR: shasum or sha1sum not found"
    if [[ "$(uname)" == "Darwin" ]]; then
      echo "    hint: shasum ships with macOS — check your PATH"
    else
      echo "    hint: install coreutils (apt install coreutils / dnf install coreutils)"
    fi
    missing=1
  fi

  # lsof (warn only)
  if command -v lsof &>/dev/null; then
    echo "  lsof found"
  else
    echo "  WARNING: lsof not found — port-in-use detection will be unavailable"
    if [[ "$(uname)" == "Darwin" ]]; then
      echo "    hint: lsof ships with macOS — check your PATH"
    else
      echo "    hint: install lsof (apt install lsof / dnf install lsof)"
    fi
  fi

  # git (critical)
  if command -v git &>/dev/null; then
    echo "  git found"
  else
    echo "  ERROR: git not found"
    if [[ "$(uname)" == "Darwin" ]]; then
      echo "    hint: install Xcode Command Line Tools (xcode-select --install)"
    else
      echo "    hint: install git (apt install git / dnf install git)"
    fi
    missing=1
  fi

  if (( missing )); then
    echo ""
    echo "Critical dependencies missing. Aborting."
    exit 1
  fi
}

setup_global_gitignore() {
  local excludes_file
  excludes_file=$(git config --global core.excludesfile 2>/dev/null || true)

  # Expand ~ to $HOME
  if [[ -n "$excludes_file" ]]; then
    excludes_file="${excludes_file/#\~/$HOME}"
  fi

  # If not set, create a default
  if [[ -z "$excludes_file" ]]; then
    excludes_file="$HOME/.gitignore_global"
    git config --global core.excludesfile "$excludes_file"
    echo "  Set core.excludesfile to $excludes_file"
  fi

  # Create file if it doesn't exist
  if [[ ! -f "$excludes_file" ]]; then
    touch "$excludes_file"
  fi

  # Append .port if not already present
  if ! grep -qF '.port' "$excludes_file" 2>/dev/null; then
    echo ".port" >> "$excludes_file"
    echo "  Added .port to $excludes_file"
  else
    echo "  .port already in $excludes_file"
  fi
}

verify_installation() {
  local shell_name="$1"
  local plugin_path="$2"

  echo ""
  echo "Verifying installation..."

  if [[ ! -f "$plugin_path" ]]; then
    echo "  WARNING: Plugin file not found: $plugin_path"
    return 0
  fi

  local result
  case "$shell_name" in
    bash)
      result=$(bash -c "
        source \"$plugin_path\" 2>/dev/null
        _portcullis_compute_port /tmp
      " 2>/dev/null) || true
      ;;
    zsh)
      result=$(zsh -c "
        source \"$plugin_path\" 2>/dev/null
        _portcullis_compute_port /tmp
      " 2>/dev/null) || true
      ;;
    fish)
      result=$(fish -c "
        source \"$plugin_path\" 2>/dev/null
        _portcullis_compute_port /tmp
      " 2>/dev/null) || true
      ;;
    *)
      echo "  Skipping verification for unknown shell: $shell_name"
      return 0
      ;;
  esac

  if [[ "$result" == "3897" ]]; then
    echo "  PASS: port(\"/tmp\") = 3897"
  else
    echo "  WARNING: port(\"/tmp\") = ${result:-<empty>} (expected 3897)"
    echo "  The plugin may not work correctly. Run 'portcullis doctor' after activation."
  fi
}

# --- Existing install functions ---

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

# --- Main flow ---

echo "Checking prerequisites..."
check_prerequisites

echo ""
echo "Installing portcullis..."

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
echo "Setting up global gitignore..."
setup_global_gitignore

# Verify
case "$CURRENT_SHELL" in
  bash) verify_installation "bash" "$SCRIPT_DIR/bash/portcullis.bash" ;;
  zsh)  verify_installation "zsh" "$SCRIPT_DIR/zsh/portcullis.plugin.zsh" ;;
  fish) verify_installation "fish" "$SCRIPT_DIR/fish/portcullis.fish" ;;
esac

echo ""
echo "Installation complete!"
echo ""

# Print activation instructions
case "$CURRENT_SHELL" in
  zsh)
    if [[ -d "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/portcullis" ]]; then
      echo "Add 'portcullis' to your plugins in ~/.zshrc, then:"
    else
      echo "Activate now with:"
    fi
    echo "  source ~/.zshrc"
    ;;
  bash)
    echo "Activate now with:"
    echo "  source ~/.bashrc"
    ;;
  fish)
    echo "Activate now with:"
    echo "  source ~/.config/fish/conf.d/portcullis.fish"
    ;;
  *)
    echo "Restart your shell to activate."
    ;;
esac
