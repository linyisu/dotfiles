#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
BACKUP_CREATED=0

INSTALL_PACKAGES=1
INSTALL_FONTS=1
SYNC_NVIM=1
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --links-only    Only create symlinks (skip pacman and font download)
  --no-packages   Skip pacman package installation
  --no-fonts      Skip MapleMono-NF-CN font download
  --no-nvim-sync  Skip headless Neovim plugin pre-sync
  --dry-run       Print actions without modifying the system
  -h, --help      Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --links-only)
      INSTALL_PACKAGES=0
      INSTALL_FONTS=0
      SYNC_NVIM=0
      ;;
    --no-packages) INSTALL_PACKAGES=0 ;;
    --no-fonts) INSTALL_FONTS=0 ;;
    --no-nvim-sync) SYNC_NVIM=0 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

info() { printf '\033[1;34m[info]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[ok]\033[0m   %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }

run() {
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

backup_and_link() {
  local src="$1"
  local dst="$2"

  if [[ ! -e "$src" ]]; then
    warn "Source missing, skipping: $src"
    return 0
  fi

  if [[ -L "$dst" ]] && [[ "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
    ok "Already linked: $dst"
    return 0
  fi

  run mkdir -p "$(dirname "$dst")"

  if [[ -e "$dst" || -L "$dst" ]]; then
    local rel="${dst#"$HOME"/}"
    local backup_target="$BACKUP_DIR/$rel"
    if [[ $BACKUP_CREATED -eq 0 ]]; then
      info "Backing up existing configs to $BACKUP_DIR"
      BACKUP_CREATED=1
    fi
    run mkdir -p "$(dirname "$backup_target")"
    run mv "$dst" "$backup_target"
  fi

  run ln -sfn "$src" "$dst"
  ok "Linked $dst -> $src"
}

install_packages() {
  if ! command -v pacman >/dev/null 2>&1; then
    warn "pacman not found; skipping package installation."
    return 0
  fi

  local pkgs=()
  while IFS= read -r line; do
    line="${line%%#*}"
    line="${line// /}"
    [[ -n "$line" ]] && pkgs+=("$line")
  done < "$DOTFILES_DIR/pkglist.txt"

  if [[ ${#pkgs[@]} -eq 0 ]]; then
    return 0
  fi

  info "Installing ${#pkgs[@]} packages via pacman..."
  run sudo pacman -Syu --needed --noconfirm "${pkgs[@]}"
}

install_maple_font() {
  local font_dir="$HOME/.local/share/fonts/MapleMono-NF-CN"

  if command -v fc-list >/dev/null 2>&1 && fc-list : family 2>/dev/null | grep -qi "Maple Mono NF CN"; then
    ok "Font already available: Maple Mono NF CN"
    return 0
  fi

  if [[ -d "$font_dir" ]] && compgen -G "$font_dir/*.ttf" >/dev/null; then
    ok "Font files already present in $font_dir"
    command -v fc-cache >/dev/null 2>&1 && run fc-cache -f "$HOME/.local/share/fonts"
    return 0
  fi

  local url="https://github.com/subframe7536/maple-font/releases/latest/download/MapleMono-NF-CN-unhinted.zip"
  info "Downloading Maple Mono NF CN font..."

  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] download %s -> %s\n' "$url" "$font_dir"
    return 0
  fi

  local tmp_dir
  tmp_dir="$(mktemp -d)"
  if curl -fL --retry 2 --connect-timeout 15 -o "$tmp_dir/maple.zip" "$url"; then
    mkdir -p "$font_dir"
    unzip -oq "$tmp_dir/maple.zip" -d "$font_dir"
    if command -v fc-cache >/dev/null 2>&1; then
      fc-cache -f "$HOME/.local/share/fonts"
    fi
    ok "Installed Maple Mono NF CN to $font_dir"
  else
    warn "Failed to download Maple Mono NF CN (check network/proxy). You can copy ~/.local/share/fonts/MapleMono-NF-CN manually later."
  fi
  rm -rf "$tmp_dir"
}

link_configs() {
  info "Linking home dotfiles..."
  backup_and_link "$DOTFILES_DIR/home/.bashrc" "$HOME/.bashrc"
  backup_and_link "$DOTFILES_DIR/home/.bash_profile" "$HOME/.bash_profile"
  backup_and_link "$DOTFILES_DIR/home/.gitconfig" "$HOME/.gitconfig"

  info "Linking ~/.config files..."
  backup_and_link "$DOTFILES_DIR/config/ghostty" "$HOME/.config/ghostty"
  backup_and_link "$DOTFILES_DIR/config/nvim" "$HOME/.config/nvim"
  backup_and_link "$DOTFILES_DIR/config/zed" "$HOME/.config/zed"
  backup_and_link "$DOTFILES_DIR/config/yazi" "$HOME/.config/yazi"
  backup_and_link "$DOTFILES_DIR/config/lsd" "$HOME/.config/lsd"
  backup_and_link "$DOTFILES_DIR/config/fontconfig" "$HOME/.config/fontconfig"
  backup_and_link "$DOTFILES_DIR/config/git/ignore" "$HOME/.config/git/ignore"
  backup_and_link "$DOTFILES_DIR/config/niri" "$HOME/.config/niri"
  backup_and_link "$DOTFILES_DIR/config/noctalia/config.toml" "$HOME/.config/noctalia/config.toml"
  backup_and_link "$DOTFILES_DIR/config/jj/config.toml" "$HOME/.config/jj/config.toml"
  backup_and_link "$DOTFILES_DIR/config/jj-bond" "$HOME/.config/jj-bond"
  backup_and_link "$DOTFILES_DIR/config/xdg-terminals.list" "$HOME/.config/xdg-terminals.list"
  backup_and_link "$DOTFILES_DIR/config/niri-xdg-terminals.list" "$HOME/.config/niri-xdg-terminals.list"

  # Link fish files individually so local fish_variables stays outside git.
  backup_and_link "$DOTFILES_DIR/config/fish/config.fish" "$HOME/.config/fish/config.fish"
  backup_and_link "$DOTFILES_DIR/config/fish/conf.d" "$HOME/.config/fish/conf.d"
  backup_and_link "$DOTFILES_DIR/config/fish/functions" "$HOME/.config/fish/functions"

  # Link environment.d snippets individually so desktop-specific files aren't clobbered.
  backup_and_link "$DOTFILES_DIR/config/environment.d/05-locale.conf" "$HOME/.config/environment.d/05-locale.conf"
  backup_and_link "$DOTFILES_DIR/config/environment.d/10-terminal.conf" "$HOME/.config/environment.d/10-terminal.conf"
}

sync_nvim_plugins() {
  if ! command -v nvim >/dev/null 2>&1; then
    return 0
  fi
  info "Pre-installing Neovim plugins (lazy.nvim) and formatters (Mason)..."
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] nvim --headless "+Lazy! sync" +qa\n'
    printf '[dry-run] nvim --headless "+MasonInstall prettierd taplo stylua shfmt" +qa\n'
    return 0
  fi
  if ! nvim --headless "+Lazy! sync" +qa; then
    warn "Neovim plugin sync had warnings/errors; plugins will finish installing on first interactive launch."
  else
    ok "Neovim plugins synced"
  fi
  if ! nvim --headless "+MasonInstall prettierd taplo stylua shfmt" +qa; then
    warn "Mason formatter install had warnings/errors; you can run :MasonInstall inside Neovim later."
  else
    ok "Mason formatters installed"
  fi
}

if [[ $INSTALL_PACKAGES -eq 1 ]]; then
  install_packages
fi

if [[ $INSTALL_FONTS -eq 1 ]]; then
  install_maple_font
fi

link_configs

if [[ $SYNC_NVIM -eq 1 ]]; then
  sync_nvim_plugins
fi

echo
ok "Done! Open Ghostty or start a new shell to apply everything."
