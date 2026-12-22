#!/usr/bin/env bash
# Link these dotfiles into your home folder and download the shell and tmux plugins.
#
#   ./install.sh                  everything
#   ./install.sh zsh tmux         only these packages
#   ./install.sh --plugins-only   only download the plugins
#   ./install.sh --dry-run        show what would happen, change nothing
#
# Files that are in the way are moved to ~/.dotfiles-backup/<time>/, never deleted.
# Needs git and stow. Does not use sudo and does not install system packages.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
HOME_REAL="$(cd "$HOME" && pwd -P)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
ALL_PACKAGES=(zsh starship tmux nvim git alacritty hypr hypr-base waybar rofi)
NEEDS_BASE=(hypr hypr-base waybar rofi) # these only make sense on top of JaKooLit's setup

DRY_RUN=0
PLUGINS_ONLY=0
PACKAGES=()

say() { printf '==> %s\n' "$*"; }
warn() { printf '!!  %s\n' "$*" >&2; }
die() { warn "$*"; exit 1; }
run() {
  if ((DRY_RUN)); then printf '    would run: %s\n' "$*"; else "$@"; fi
}

for arg in "$@"; do
  case "$arg" in
  --dry-run) DRY_RUN=1 ;;
  --plugins-only) PLUGINS_ONLY=1 ;;
  -h | --help) sed -n '2,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 0 ;;
  -*) die "Unknown option: $arg (see --help)" ;;
  *)
    [[ " ${ALL_PACKAGES[*]} " == *" $arg "* ]] || die "Unknown package: $arg (choose from: ${ALL_PACKAGES[*]})"
    PACKAGES+=("$arg")
    ;;
  esac
done
((${#PACKAGES[@]})) || PACKAGES=("${ALL_PACKAGES[@]}")

has_package() { [[ " ${PACKAGES[*]} " == *" $1 "* ]]; }

for tool in git stow; do
  command -v "$tool" >/dev/null || die "$tool is missing. Install it first: sudo pacman -S $tool"
done

if ((!PLUGINS_ONLY)) && [[ ! -d $HOME/.config/hypr/scripts ]]; then
  kept=() skipped=()
  for p in "${PACKAGES[@]}"; do
    if [[ " ${NEEDS_BASE[*]} " == *" $p "* ]]; then skipped+=("$p"); else kept+=("$p"); fi
  done
  if ((${#skipped[@]})); then
    warn "Skipping ${skipped[*]}: install https://github.com/JaKooLit/Hyprland-Dots first, then run ./install.sh ${skipped[*]}"
  fi
  PACKAGES=("${kept[@]}")
fi

# Stop if a file or one of its folders is already a link to somewhere else, for example another
# copy of this repo. Moving files through such a link would change that other place.
# Otherwise print the files that have to be moved out of the way.
find_conflicts() {
  local pkg="$1" rel target dir real
  while IFS= read -r -d '' rel; do
    target="$HOME/$rel"
    real="$(realpath -m "$target")"
    [[ $real == "$REPO/$pkg/$rel" ]] && continue # already linked to this repo
    dir="$(dirname "$rel")"
    [[ $(realpath -m "$HOME/$dir") == "$(realpath -ms "$HOME_REAL/$dir")" ]] ||
      die "$HOME/$dir already links somewhere else ($(realpath -m "$HOME/$dir")). Unlink it first. Nothing was changed."
    [[ -L $target ]] &&
      die "$target already links to $(readlink "$target"). Unlink it first. Nothing was changed."
    [[ -e $target ]] && printf '%s\0' "$rel"
  done < <(cd "$REPO/$pkg" && git ls-files -z)
  return 0
}

link_packages() {
  local pkg rel list
  list="$(mktemp)"
  # check every package before touching anything
  for pkg in "${PACKAGES[@]}"; do find_conflicts "$pkg" >>"$list"; done

  while IFS= read -r -d '' rel; do
    say "Backing up ~/$rel"
    run mkdir -p "$BACKUP/$(dirname "$rel")"
    run mv "$HOME/$rel" "$BACKUP/$rel"
  done <"$list"
  rm -f "$list"

  for pkg in "${PACKAGES[@]}"; do
    say "Linking $pkg"
    run stow --dir="$REPO" --target="$HOME" "$pkg"
  done
}

# get_plugin <github repo> <tag or commit> <folder>
get_plugin() {
  local repo="$1" version="$2" dest="$3"
  if [[ -d $dest && -n $(ls -A "$dest") ]]; then
    say "Already there: $dest"
    return 0
  fi
  say "Downloading $repo ($version)"
  ((DRY_RUN)) && return 0
  mkdir -p "$dest"
  git -C "$dest" init -q
  git -C "$dest" fetch -q --depth 1 "https://github.com/$repo" "$version" ||
    { rm -rf "$dest/.git"; die "Could not download $repo. Check your connection and run this again."; }
  git -C "$dest" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

if ((!PLUGINS_ONLY)) && ((${#PACKAGES[@]})); then link_packages; fi

if has_package zsh; then
  zsh_plugins="${XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins"
  get_plugin zsh-users/zsh-autosuggestions v0.7.1 "$zsh_plugins/zsh-autosuggestions"
  get_plugin zsh-users/zsh-syntax-highlighting 5eb677bb0fa9a3e60f0eff031dc13926e093df92 "$zsh_plugins/zsh-syntax-highlighting"
fi

if has_package tmux; then
  tmux_plugins="$HOME/.config/tmux/plugins"
  get_plugin tmux-plugins/tpm v3.1.0 "$tmux_plugins/tpm"
  get_plugin catppuccin/tmux v2.3.2 "$tmux_plugins/catppuccin"
fi

say "Done."
has_package tmux && echo "    In tmux, press Ctrl+A then Shift+I once to download the remaining plugins."
has_package nvim && echo "    Open nvim once and let it download its plugins."
exit 0
