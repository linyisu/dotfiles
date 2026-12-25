#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
BACKUP_CREATED=0
BACKED_UP_FILES=()

INSTALL_PACKAGES=1
INSTALL_FONTS=1
SYNC_NVIM=1
SYNC_YAZI=1
SYNC_IME=1
ADOPT_LOCAL=1
SKIP_EXISTING=0
OVERWRITE_GUI=0
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --links-only       Only update symlinks and GTK/Nautilus bookmarks
  --no-packages      Skip pacman package installation
  --no-fonts         Skip MapleMono-NF-CN font download
  --no-nvim-sync     Skip headless Neovim plugin pre-sync
  --no-yazi-sync     Skip Yazi plugin installation (ya pkg install)
  --no-ime-sync      Skip Rime schema deploy and fcitx5 hot reload
  --no-adopt-local   Do not migrate existing machine configs into *.local overrides
  --skip-existing    Keep existing non-dotfile configs untouched (only fill missing ones)
  --overwrite-gui    Also replace existing local GUI-managed configs (Noctalia, Zed, DMS, Fcitx5 profile)
  --dry-run          Print actions without modifying the system
  -h, --help         Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --links-only)
      INSTALL_PACKAGES=0
      INSTALL_FONTS=0
      SYNC_NVIM=0
      SYNC_YAZI=0
      SYNC_IME=0
      ;;
    --no-packages) INSTALL_PACKAGES=0 ;;
    --no-fonts) INSTALL_FONTS=0 ;;
    --no-nvim-sync) SYNC_NVIM=0 ;;
    --no-yazi-sync) SYNC_YAZI=0 ;;
    --no-ime-sync) SYNC_IME=0 ;;
    --no-adopt-local) ADOPT_LOCAL=0 ;;
    --skip-existing) SKIP_EXISTING=1 ;;
    --overwrite-gui) OVERWRITE_GUI=1 ;;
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

is_inside_dotfiles() {
  local resolved
  resolved="$(readlink -f "$1" 2>/dev/null || true)"
  [[ -n "$resolved" && ( "$resolved" == "$DOTFILES_DIR" || "$resolved" == "$DOTFILES_DIR"/* ) ]]
}

backup_path() {
  local dst="$1"
  local rel="${dst#"$HOME"/}"
  local backup_target="$BACKUP_DIR/$rel"
  if [[ $BACKUP_CREATED -eq 0 ]]; then
    info "Backing up replaced files to $BACKUP_DIR"
    BACKUP_CREATED=1
  fi
  BACKED_UP_FILES+=("$rel")
  run mkdir -p "$(dirname "$backup_target")"
  run mv "$dst" "$backup_target"
}

# Ensure $1 (and every ancestor under $HOME) is a real local directory rather than
# an older whole-directory symlink pointing into $DOTFILES_DIR.
ensure_real_dir() {
  local dir="$1"
  local rel="${dir#"$HOME"/}"
  if [[ "$rel" == "$dir" ]]; then
    run mkdir -p "$dir"
    return 0
  fi

  local cur="$HOME"
  local part
  local parts=()
  IFS='/' read -r -a parts <<< "$rel"
  for part in "${parts[@]}"; do
    [[ -z "$part" ]] && continue
    cur="$cur/$part"
    if [[ -L "$cur" ]]; then
      if is_inside_dotfiles "$cur"; then
        run rm "$cur"
        info "Converted whole-directory symlink to local directory: $cur"
      else
        backup_path "$cur"
      fi
    fi
  done
  run mkdir -p "$dir"
}

# Detach a runtime/machine-generated file that was previously symlinked into $DOTFILES_DIR
# by materializing a local copy instead of deleting it.
detach_dotfiles_link() {
  local dst="$1"
  if [[ -L "$dst" ]] && is_inside_dotfiles "$dst"; then
    local resolved
    resolved="$(readlink -f "$dst" 2>/dev/null || true)"
    run rm "$dst"
    if [[ -n "$resolved" && -f "$resolved" ]]; then
      run cp "$resolved" "$dst"
      info "Materialized local copy from repo symlink: $dst"
    else
      info "Unlinked broken machine-local symlink: $dst"
    fi
  fi
}

# For GUI-managed / per-machine configs (Noctalia, Zed, DMS, Fcitx5 profile):
# - If already symlinked into $DOTFILES_DIR, keep the link (primary machine stays synced).
# - If missing, seed a real local copy so GUI apps can save without breaking symlinks.
# - If a real local file already exists, keep it untouched unless --overwrite-gui is passed.
seed_or_keep_gui_config() {
  local src="$1"
  local dst="$2"

  if [[ ! -e "$src" ]]; then
    warn "Source missing, skipping: $src"
    return 0
  fi

  local parent
  parent="$(dirname "$dst")"
  ensure_real_dir "$parent"

  if [[ -L "$dst" ]] && is_inside_dotfiles "$dst"; then
    ok "Already linked (GUI config): $dst"
    return 0
  fi

  if [[ $OVERWRITE_GUI -eq 1 ]]; then
    backup_and_link "$src" "$dst"
    return 0
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    ok "Kept existing local GUI config: $dst"
    return 0
  fi

  run cp "$src" "$dst"
  ok "Seeded initial GUI config: $dst"
}

# Remove broken symlinks inside $1 that point into $DOTFILES_DIR (e.g. after renaming/deleting
# a tracked Neovim plugin file), while never touching real local files.
prune_broken_dotfiles_links() {
  local dir="$1"
  [[ -d "$dir" ]] || return 0
  local link target
  while IFS= read -r -d '' link; do
    target="$(readlink "$link" 2>/dev/null || true)"
    if [[ "$target" == "$DOTFILES_DIR"/* && ! -e "$link" ]]; then
      run rm "$link"
      info "Pruned stale dotfiles symlink: $link"
    fi
  done < <(find "$dir" -type l -print0 2>/dev/null)
}

backup_and_link() {
  local src="$1"
  local dst="$2"

  if [[ ! -e "$src" ]]; then
    warn "Source missing, skipping: $src"
    return 0
  fi

  local parent
  parent="$(dirname "$dst")"
  ensure_real_dir "$parent"

  # If $dst is already a direct symlink (not resolved via a dry-run parent symlink) to $src:
  if [[ -L "$dst" ]] && ! is_inside_dotfiles "$parent" && [[ "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
    ok "Already linked: $dst"
    return 0
  fi

  # In --dry-run mode, if an ancestor directory is still a symlink into $DOTFILES_DIR,
  # $dst currently resolves to the repo file itself; don't treat it as a foreign file.
  if [[ $DRY_RUN -eq 1 ]] && is_inside_dotfiles "$parent"; then
    run ln -sfn "$src" "$dst"
    ok "Linked $dst -> $src"
    return 0
  fi

  if [[ -e "$dst" || -L "$dst" ]]; then
    if [[ $SKIP_EXISTING -eq 1 ]] && ! is_inside_dotfiles "$dst"; then
      info "Skipping existing file (--skip-existing): $dst"
      return 0
    fi
    backup_path "$dst"
  fi

  run ln -sfn "$src" "$dst"
  ok "Linked $dst -> $src"
}

link_dir_files() {
  local src_dir="$1"
  local dst_dir="$2"
  [[ -d "$src_dir" ]] || return 0
  ensure_real_dir "$dst_dir"

  local item base
  for item in "$src_dir"/*; do
    [[ -e "$item" ]] || continue
    base="$(basename "$item")"
    case "$base" in
      local|local.*|*.local|nvim-pack-lock.json) continue ;;
    esac
    if [[ -d "$item" ]]; then
      link_dir_files "$item" "$dst_dir/$base"
    else
      backup_and_link "$item" "$dst_dir/$base"
    fi
  done
}

# Preserve existing machine configs into *.local override files before replacing base files,
# so running install.sh on another computer does not wipe out its monitors, GPU, PATH, or Git identity.
adopt_existing_configs() {
  [[ $ADOPT_LOCAL -eq 1 && $SKIP_EXISTING -eq 0 ]] || return 0

  # 1. Niri: extract active `output "..." { ... }`, `render-drm-device`, and extra `spawn-at-startup` into local.kdl
  local niri_cfg="$HOME/.config/niri/config.kdl"
  local niri_local="$HOME/.config/niri/local.kdl"
  if [[ -f "$niri_cfg" && ! -L "$niri_cfg" ]] && ! is_inside_dotfiles "$niri_cfg" && [[ ! -e "$niri_local" ]]; then
    local extracted
    extracted="$(awk '
      BEGIN { in_out = 0; depth = 0; out_buf = ""; drm_buf = ""; spawn_buf = "" }
      !in_out && /^[[:space:]]*output[[:space:]]+"/ {
        in_out = 1
        depth = 0
      }
      in_out {
        out_buf = out_buf $0 "\n"
        line = $0
        sub(/\/\/.*/, "", line)
        for (i = 1; i <= length(line); i++) {
          c = substr(line, i, 1)
          if (c == "{") depth++
          else if (c == "}") depth--
        }
        if (depth <= 0 && out_buf ~ /\{/) {
          in_out = 0
          out_buf = out_buf "\n"
        }
        next
      }
      /^[[:space:]]*render-drm-device[[:space:]]+"/ {
        drm_buf = drm_buf "    " $0 "\n"
      }
      /^[[:space:]]*spawn-at-startup[[:space:]]+/ && $0 !~ /"noctalia"/ {
        spawn_buf = spawn_buf $0 "\n"
      }
      END {
        if (out_buf != "") printf "%s", out_buf
        if (spawn_buf != "") printf "%s\n", spawn_buf
        if (drm_buf != "") printf "debug {\n%s}\n", drm_buf
      }
    ' "$niri_cfg")"
    if [[ -n "$extracted" ]]; then
      if [[ $DRY_RUN -eq 1 ]]; then
        printf '[dry-run] preserve monitor/GPU/startup settings -> %s\n' "$niri_local"
      else
        mkdir -p "$(dirname "$niri_local")"
        {
          printf '// Auto-preserved from previous ~/.config/niri/config.kdl by dotfiles install.sh\n\n'
          printf '%s\n' "$extracted"
        } > "$niri_local"
      fi
      ok "Preserved machine monitor/GPU/startup rules -> $niri_local"
    fi
  fi

  # 2. Bash: ~/.bashrc -> ~/.bashrc.local (skip if identical to /etc/skel/.bashrc)
  local bashrc="$HOME/.bashrc"
  local bashrc_local="$HOME/.bashrc.local"
  if [[ -f "$bashrc" && ! -L "$bashrc" ]] && ! is_inside_dotfiles "$bashrc" && [[ ! -e "$bashrc_local" ]]; then
    if [[ ! -f /etc/skel/.bashrc ]] || ! cmp -s "$bashrc" /etc/skel/.bashrc; then
      if [[ $DRY_RUN -eq 1 ]]; then
        printf '[dry-run] migrate %s -> %s\n' "$bashrc" "$bashrc_local"
      else
        {
          printf '# Auto-preserved from previous ~/.bashrc by dotfiles install.sh\n'
          sed -E 's/^([[:space:]]*exec[[:space:]]+fish)/# [handled by dotfiles .bashrc] \1/' "$bashrc"
        } > "$bashrc_local"
      fi
      ok "Preserved existing Bash config -> $bashrc_local"
    fi
  fi

  # 3. Bash profile: ~/.bash_profile -> ~/.bash_profile.local
  local bash_prof="$HOME/.bash_profile"
  local bash_prof_local="$HOME/.bash_profile.local"
  if [[ -f "$bash_prof" && ! -L "$bash_prof" ]] && ! is_inside_dotfiles "$bash_prof" && [[ ! -e "$bash_prof_local" ]]; then
    if [[ ! -f /etc/skel/.bash_profile ]] || ! cmp -s "$bash_prof" /etc/skel/.bash_profile; then
      if [[ $DRY_RUN -eq 1 ]]; then
        printf '[dry-run] migrate %s -> %s\n' "$bash_prof" "$bash_prof_local"
      else
        {
          printf '# Auto-preserved from previous ~/.bash_profile by dotfiles install.sh\n'
          grep -Ev '(\.|source)[[:space:]]+(~|\$HOME)/\.bashrc' "$bash_prof" || true
        } > "$bash_prof_local"
      fi
      ok "Preserved existing Bash profile -> $bash_prof_local"
    fi
  fi

  # 4. Fish: ~/.config/fish/config.fish -> ~/.config/fish/local.fish
  local fish_cfg="$HOME/.config/fish/config.fish"
  local fish_local="$HOME/.config/fish/local.fish"
  if [[ -f "$fish_cfg" && ! -L "$fish_cfg" ]] && ! is_inside_dotfiles "$fish_cfg" && [[ ! -e "$fish_local" ]]; then
    if grep -Eqv '^[[:space:]]*(#|$)' "$fish_cfg"; then
      if [[ $DRY_RUN -eq 1 ]]; then
        printf '[dry-run] migrate %s -> %s\n' "$fish_cfg" "$fish_local"
      else
        mkdir -p "$(dirname "$fish_local")"
        cp "$fish_cfg" "$fish_local"
      fi
      ok "Preserved existing Fish config -> $fish_local"
    fi
  fi

  # 5. Git: ~/.gitconfig -> ~/.gitconfig.local
  local gitcfg="$HOME/.gitconfig"
  local gitcfg_local="$HOME/.gitconfig.local"
  if [[ -f "$gitcfg" && ! -L "$gitcfg" ]] && ! is_inside_dotfiles "$gitcfg" && [[ ! -e "$gitcfg_local" ]]; then
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '[dry-run] migrate %s -> %s\n' "$gitcfg" "$gitcfg_local"
    else
      cp "$gitcfg" "$gitcfg_local"
    fi
    ok "Preserved existing Git config -> $gitcfg_local"
  fi

  # 6. Jujutsu: ~/.config/jj/config.toml -> ~/.config/jj/conf.d/99-local.toml
  local jj_cfg="$HOME/.config/jj/config.toml"
  local jj_local="$HOME/.config/jj/conf.d/99-local.toml"
  if [[ -f "$jj_cfg" && ! -L "$jj_cfg" ]] && ! is_inside_dotfiles "$jj_cfg" && [[ ! -e "$jj_local" ]]; then
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '[dry-run] migrate %s -> %s\n' "$jj_cfg" "$jj_local"
    else
      mkdir -p "$(dirname "$jj_local")"
      cp "$jj_cfg" "$jj_local"
    fi
    ok "Preserved existing Jujutsu config -> $jj_local"
  fi

  # 7. Ghostty: ~/.config/ghostty/config -> ~/.config/ghostty/local
  local ghostty_cfg="$HOME/.config/ghostty/config"
  local ghostty_local="$HOME/.config/ghostty/local"
  if [[ -f "$ghostty_cfg" && ! -L "$ghostty_cfg" ]] && ! is_inside_dotfiles "$ghostty_cfg" && [[ ! -e "$ghostty_local" ]]; then
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '[dry-run] migrate %s -> %s\n' "$ghostty_cfg" "$ghostty_local"
    else
      mkdir -p "$(dirname "$ghostty_local")"
      cp "$ghostty_cfg" "$ghostty_local"
    fi
    ok "Preserved existing Ghostty config -> $ghostty_local"
  fi
}

sync_gtk_bookmarks() {
  local tpl="$DOTFILES_DIR/config/gtk/bookmarks"
  [[ -f "$tpl" ]] || return 0

  info "Syncing Nautilus / GTK sidebar bookmarks..."
  local gtk4_dir="$HOME/.config/gtk-4.0"
  local gtk3_dir="$HOME/.config/gtk-3.0"
  local gtk4_bm="$gtk4_dir/bookmarks"
  local gtk3_bm="$gtk3_dir/bookmarks"

  ensure_real_dir "$gtk4_dir"
  ensure_real_dir "$gtk3_dir"

  local merged=()
  local seen_uris=()

  add_bookmark_line() {
    local line="$1"
    [[ -z "${line//[[:space:]]/}" || "$line" == \#* ]] && return 0
    local uri="${line%% *}"
    local u
    for u in "${seen_uris[@]+"${seen_uris[@]}"}"; do
      [[ "$u" == "$uri" ]] && return 0
    done
    seen_uris+=("$uri")
    merged+=("$line")
  }

  local line expanded
  while IFS= read -r line || [[ -n "$line" ]]; do
    expanded="${line//\$HOME/$HOME}"
    add_bookmark_line "$expanded"

    # Ensure local bookmarked directories under $HOME exist so Nautilus sidebar items work immediately
    local uri="${expanded%% *}"
    if [[ "$uri" == "file://$HOME/"* ]]; then
      local target_dir="${uri#file://}"
      [[ -d "$target_dir" ]] || run mkdir -p "$target_dir"
    fi
  done < "$tpl"

  # Preserve any extra bookmarks already present on this machine (NAS, extra project dirs, etc.)
  local existing_file
  for existing_file in "$gtk4_bm" "$gtk3_bm"; do
    if [[ -f "$existing_file" ]]; then
      while IFS= read -r line || [[ -n "$line" ]]; do
        add_bookmark_line "$line"
      done < "$existing_file"
    fi
  done

  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] write %d bookmark(s) -> %s\n' "${#merged[@]}" "$gtk4_bm"
  else
    # If gtk4_bm was previously a symlink, replace with a local file (Nautilus writes atomically)
    [[ -L "$gtk4_bm" ]] && rm "$gtk4_bm"
    printf '%s\n' "${merged[@]}" > "$gtk4_bm"
  fi
  ok "Synced ${#merged[@]} Nautilus/GTK sidebar bookmark(s) in $gtk4_bm"

  # Point GTK3 bookmarks to GTK4 bookmarks so GTK3 file dialogs and GTK4 Nautilus stay in sync
  if [[ -L "$gtk3_bm" ]] && [[ "$(readlink "$gtk3_bm")" == "../gtk-4.0/bookmarks" ]]; then
    ok "Already linked: $gtk3_bm -> ../gtk-4.0/bookmarks"
  else
    if [[ -e "$gtk3_bm" || -L "$gtk3_bm" ]]; then
      backup_path "$gtk3_bm"
    fi
    run ln -sfn "../gtk-4.0/bookmarks" "$gtk3_bm"
    ok "Linked $gtk3_bm -> ../gtk-4.0/bookmarks"
  fi

  # Seed XDG user-dirs only if missing (never clobber an existing machine's user-dirs layout)
  if [[ ! -e "$HOME/.config/user-dirs.dirs" && -f "$DOTFILES_DIR/config/xdg/user-dirs.dirs" ]]; then
    run cp "$DOTFILES_DIR/config/xdg/user-dirs.dirs" "$HOME/.config/user-dirs.dirs"
    if [[ ! -e "$HOME/.config/user-dirs.locale" && -f "$DOTFILES_DIR/config/xdg/user-dirs.locale" ]]; then
      run cp "$DOTFILES_DIR/config/xdg/user-dirs.locale" "$HOME/.config/user-dirs.locale"
    fi
    ok "Seeded initial ~/.config/user-dirs.dirs"
  fi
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

  install_ime_wanxiang_packages
}

install_ime_wanxiang_packages() {
  local ime_pkgs=(rime-wanxiang-pinyin rime-wanxiang-gram-zh-hans)
  local missing=()
  local p
  for p in "${ime_pkgs[@]}"; do
    if ! pacman -Q "$p" >/dev/null 2>&1; then
      missing+=("$p")
    fi
  done

  if [[ ${#missing[@]} -eq 0 ]]; then
    ok "Wanxiang Rime packages already installed"
    return 0
  fi

  local all_in_sync=1
  for p in "${missing[@]}"; do
    if ! pacman -Si "$p" >/dev/null 2>&1; then
      all_in_sync=0
      break
    fi
  done

  if [[ $all_in_sync -eq 1 ]]; then
    info "Installing Wanxiang Rime packages via pacman: ${missing[*]}"
    run sudo pacman -S --needed --noconfirm "${missing[@]}"
  elif command -v paru >/dev/null 2>&1; then
    info "Installing Wanxiang Rime packages via paru: ${missing[*]}"
    run paru -S --needed --noconfirm "${missing[@]}"
  elif command -v yay >/dev/null 2>&1; then
    info "Installing Wanxiang Rime packages via yay: ${missing[*]}"
    run yay -S --needed --noconfirm "${missing[@]}"
  else
    warn "Could not auto-install ${missing[*]} (not in pacman repos and no paru/yay found)."
    warn "Enable [archlinuxcn] or install paru/yay, then run: paru -S ${missing[*]}"
  fi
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
  adopt_existing_configs

  info "Linking home dotfiles..."
  backup_and_link "$DOTFILES_DIR/home/.bashrc" "$HOME/.bashrc"
  backup_and_link "$DOTFILES_DIR/home/.bash_profile" "$HOME/.bash_profile"
  backup_and_link "$DOTFILES_DIR/home/.gitconfig" "$HOME/.gitconfig"

  info "Linking ~/.config files (per-file so local overrides & sibling files survive)..."
  link_dir_files "$DOTFILES_DIR/config/ghostty" "$HOME/.config/ghostty"

  # Neovim: per-file symlinks so ~/.config/nvim/lua/local.lua & local extras stay local
  local rescued_nvim_local=""
  if [[ -L "$HOME/.config/nvim" ]] && is_inside_dotfiles "$HOME/.config/nvim" && [[ -f "$DOTFILES_DIR/config/nvim/lua/local.lua" ]]; then
    rescued_nvim_local="$(mktemp)"
    cp "$DOTFILES_DIR/config/nvim/lua/local.lua" "$rescued_nvim_local"
  fi
  link_dir_files "$DOTFILES_DIR/config/nvim" "$HOME/.config/nvim"
  prune_broken_dotfiles_links "$HOME/.config/nvim"
  if [[ -n "$rescued_nvim_local" ]]; then
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '[dry-run] preserve ~/.config/nvim/lua/local.lua\n'
    elif [[ ! -e "$HOME/.config/nvim/lua/local.lua" ]]; then
      mkdir -p "$HOME/.config/nvim/lua"
      mv "$rescued_nvim_local" "$HOME/.config/nvim/lua/local.lua"
      ok "Preserved local Neovim override: ~/.config/nvim/lua/local.lua"
    else
      rm -f "$rescued_nvim_local"
    fi
  fi

  # Zed: GUI rewrites settings.json atomically — seed if missing, keep local edits intact
  seed_or_keep_gui_config "$DOTFILES_DIR/config/zed/settings.json" "$HOME/.config/zed/settings.json"
  link_dir_files "$DOTFILES_DIR/config/zed/themes" "$HOME/.config/zed/themes"

  link_dir_files "$DOTFILES_DIR/config/yazi" "$HOME/.config/yazi"
  link_dir_files "$DOTFILES_DIR/config/lsd" "$HOME/.config/lsd"

  # Use fontconfig conf.d drop-in instead of clobbering ~/.config/fontconfig/fonts.conf
  backup_and_link "$DOTFILES_DIR/config/fontconfig/fonts.conf" "$HOME/.config/fontconfig/conf.d/99-dotfiles-fonts.conf"
  backup_and_link "$DOTFILES_DIR/config/git/ignore" "$HOME/.config/git/ignore"

  # Link shared niri files while keeping machine-specific outputs/cursor/colors/local.kdl & DMS auto-generated files safe.
  backup_and_link "$DOTFILES_DIR/config/niri/config.kdl" "$HOME/.config/niri/config.kdl"
  backup_and_link "$DOTFILES_DIR/config/niri/noctalia-binds.kdl" "$HOME/.config/niri/noctalia-binds.kdl"
  ensure_real_dir "$HOME/.config/niri/dms"
  local dms_shared
  for dms_shared in alttab.kdl binds.kdl binds-next.kdl layout.kdl recent-windows.kdl wpblur.kdl; do
    seed_or_keep_gui_config "$DOTFILES_DIR/config/niri/dms/$dms_shared" "$HOME/.config/niri/dms/$dms_shared"
  done
  # Detach older repo symlinks for machine/runtime-generated DMS files by materializing local copies
  local dms_local
  for dms_local in outputs.kdl cursor.kdl colors.kdl windowrules.kdl; do
    detach_dotfiles_link "$HOME/.config/niri/dms/$dms_local"
  done

  # Noctalia: GUI rewrites config.toml — seed if missing, keep local machine setup intact
  seed_or_keep_gui_config "$DOTFILES_DIR/config/noctalia/config.toml" "$HOME/.config/noctalia/config.toml"

  backup_and_link "$DOTFILES_DIR/config/jj/config.toml" "$HOME/.config/jj/config.toml"
  link_dir_files "$DOTFILES_DIR/config/jj-bond" "$HOME/.config/jj-bond"
  backup_and_link "$DOTFILES_DIR/config/xdg-terminals.list" "$HOME/.config/xdg-terminals.list"
  backup_and_link "$DOTFILES_DIR/config/niri-xdg-terminals.list" "$HOME/.config/niri-xdg-terminals.list"

  # Link fish files individually so existing conf.d/*.fish, functions/*.fish, fish_variables, and local.fish stay intact.
  backup_and_link "$DOTFILES_DIR/config/fish/config.fish" "$HOME/.config/fish/config.fish"
  link_dir_files "$DOTFILES_DIR/config/fish/conf.d" "$HOME/.config/fish/conf.d"
  link_dir_files "$DOTFILES_DIR/config/fish/functions" "$HOME/.config/fish/functions"

  # Link environment.d snippets individually so desktop-specific files aren't clobbered.
  link_dir_files "$DOTFILES_DIR/config/environment.d" "$HOME/.config/environment.d"

  # Input method: Fcitx5 configs, standalone Mint light/dark themes, and Rime Wanxiang patches
  # (per-file symlinks so runtime caches stay local; profile kept if locally customized via GUI)
  backup_and_link "$DOTFILES_DIR/config/fcitx5/config" "$HOME/.config/fcitx5/config"
  seed_or_keep_gui_config "$DOTFILES_DIR/config/fcitx5/profile" "$HOME/.config/fcitx5/profile"
  link_dir_files "$DOTFILES_DIR/config/fcitx5/conf" "$HOME/.config/fcitx5/conf"
  link_dir_files "$DOTFILES_DIR/config/fcitx5/themes" "$HOME/.local/share/fcitx5/themes"
  link_dir_files "$DOTFILES_DIR/config/rime" "$HOME/.local/share/fcitx5/rime"

  sync_gtk_bookmarks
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

sync_yazi_plugins() {
  if ! command -v ya >/dev/null 2>&1; then
    return 0
  fi
  info "Syncing Yazi plugins (ya pkg install)..."
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '[dry-run] ya pkg install\n'
    return 0
  fi
  if ! ya pkg install; then
    warn "Yazi plugin install had warnings/errors; you can run 'ya pkg install' manually later."
  else
    ok "Yazi plugins synced"
  fi
}

sync_ime() {
  local rime_dir="$HOME/.local/share/fcitx5/rime"
  if command -v rime_deployer >/dev/null 2>&1 && [[ -d /usr/share/rime-data ]]; then
    info "Deploying Rime Wanxiang schema..."
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '[dry-run] rime_deployer --build %s /usr/share/rime-data\n' "$rime_dir"
    else
      mkdir -p "$rime_dir"
      if rime_deployer --build "$rime_dir" /usr/share/rime-data >/dev/null 2>&1; then
        ok "Rime Wanxiang schema deployed"
      else
        warn "rime_deployer reported warnings; trigger Deploy from Fcitx5 tray menu if needed."
      fi
    fi
  fi

  if command -v fcitx5-remote >/dev/null 2>&1 && pgrep -x fcitx5 >/dev/null 2>&1; then
    info "Reloading running fcitx5 instance..."
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '[dry-run] fcitx5-remote -r\n'
    elif fcitx5-remote -r; then
      ok "Fcitx5 reloaded"
    else
      warn "Failed to reload fcitx5; restart fcitx5 manually to apply theme/config changes."
    fi
  fi
}

if [[ $INSTALL_PACKAGES -eq 1 ]]; then
  install_packages
fi

if [[ $INSTALL_FONTS -eq 1 ]]; then
  install_maple_font
fi

link_configs

if [[ $SYNC_IME -eq 1 ]]; then
  sync_ime
fi

if [[ $SYNC_YAZI -eq 1 ]]; then
  sync_yazi_plugins
fi

if [[ $SYNC_NVIM -eq 1 ]]; then
  sync_nvim_plugins
fi

echo
if [[ ${#BACKED_UP_FILES[@]} -gt 0 ]]; then
  warn "Replaced ${#BACKED_UP_FILES[@]} existing file(s) (backed up to $BACKUP_DIR):"
  for rel in "${BACKED_UP_FILES[@]}"; do
    printf '  - ~/%s\n' "$rel"
  done
  echo
fi
ok "Done! Open Ghostty or start a new shell to apply everything."
