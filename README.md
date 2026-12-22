# Hyprland dotfiles

My Arch Linux desktop: Hyprland on a laptop with an NVIDIA GPU, with Zsh, tmux and Neovim. The Hyprland part sits on top of [JaKooLit's Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots). This repository holds my settings and the scripts added to it, not the whole base.

![Desktop with three tiled terminals and the bar](docs/screenshots/desktop.png)

| Wallpaper menu | tmux and Neovim |
| --- | --- |
| ![Wallpaper menu with daily suggestions](docs/screenshots/wallpaper-menu.png) | ![Terminal with tmux, Neovim and a shell](docs/screenshots/terminal.png) |

## What is in here

| Folder | What it sets up |
| --- | --- |
| `hypr` | Hyprland keybinds, window rules, look, startup apps and scripts |
| `hypr-base` | The files of the JaKooLit base that I changed: lock screen, monitors, and its wallpaper scripts moved to `awww` |
| `waybar`, `rofi` | A 12-hour clock and a trimmed Chroma Edge bar style; smaller menu text |
| `alacritty` | See-through terminal with the Catppuccin Frappe colours |
| `nvim` | Neovim, based on kickstart.nvim, with language servers, Telescope, Neo-tree and lazygit |
| `tmux` | tmux with Ctrl+A as prefix, vim-style pane movement and the Catppuccin Frappe theme |
| `zsh` | Zsh with suggestions, syntax highlighting and modern replacements for `ls`, `cat`, `find` and `du` |
| `starship` | The shell prompt |
| `git` | Aliases, side-by-side diffs with delta, and a global ignore file |
| `scripts` | Fixes for this laptop, run by hand |

## Scripts made for this setup

| Script | The problem it solves |
| --- | --- |
| [`WallpaperSuggest.sh`](hypr/.config/hypr/UserScripts/WallpaperSuggest.sh) | A large wallpaper folder is slow to browse. This puts 11 suggestions a day at the top of the wallpaper menu. It learns which folders I pick from, keeps two places for new images and two for folders I rarely use, and skips anything used in the last two weeks. |
| [`MonitorHotplugFix.sh`](hypr/.config/hypr/UserScripts/MonitorHotplugFix.sh) | Plugging in a monitor left a second, frozen cursor on screen. This listens for the monitor event and redraws the screen. |
| [`DevLayout.sh`](hypr/.config/hypr/UserScripts/DevLayout.sh) | Opens a terminal on workspace 1 and a browser on workspace 2 with one key. |
| [`setup-memory-protection.sh`](scripts/setup-memory-protection.sh) | The whole system froze when memory ran out. This sets up compressed swap and closes the heaviest browser tab first. `--undo` reverts it. |
| [`usb-reset.sh`](scripts/usb-reset.sh) | Two USB ports and Bluetooth sometimes die until a reboot. This restarts only that USB controller. |
| [`bt-reset.sh`](scripts/bt-reset.sh) | Bluetooth audio stutters after the laptop was last used in Windows. This resets the Bluetooth chip without a reboot. |
| [`bt-sync-windows-key.sh`](scripts/bt-sync-windows-key.sh) | On a dual-boot laptop, headphones paired in Windows are refused in Linux. This copies the pairing key from Windows, so both can use them. |
| [`copy-tools.zsh`](zsh/.zsh/copy-tools.zsh) | `pcopy` and `pmove` copy folders to another drive, check every file, and can continue after an interruption. `pmove` asks before it deletes the originals. |

The wallpaper menu, random and effects scripts are JaKooLit's, with changes. See [CREDITS.md](CREDITS.md) for where every part comes from.

## Install

You need Arch Linux. For the `hypr`, `hypr-base`, `waybar` and `rofi` parts, install [JaKooLit's Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots) first. These settings were last checked with version 2.3.20 of it and Hyprland 0.56.

```bash
sudo pacman -S --needed git stow zsh tmux neovim starship fzf zoxide lsd bat fd ripgrep dust lazygit git-delta github-cli jq base-devel tree-sitter-cli nodejs npm unzip
```

```bash
git clone https://github.com/SinghCodes-404/hyprland-dotfiles ~/dotfiles
```

```bash
~/dotfiles/install.sh --dry-run
```

```bash
~/dotfiles/install.sh
```

The installer links the files into your home folder with GNU Stow and downloads the Zsh and tmux plugins at fixed versions. Files that are in the way are moved to `~/.dotfiles-backup`. To install only some parts, name them: `./install.sh zsh tmux`.

Then:

1. Open tmux and press `Ctrl+A`, then `Shift+I`, to download the remaining tmux plugins.
2. Open Neovim (0.12 or newer) once and wait for its plugins to download.

### Change these before you use it

- `git/.gitconfig` has my name and email. Put your own there.
- `hypr-base/.config/hypr/monitors.conf` and `workspaces.conf` describe my two screens. Set yours, for example with `nwg-displays`.
- `UserConfigs/ENVariables.conf` and `hypr-base/.config/hypr/configs/ENVariables.conf` turn on NVIDIA settings. Comment them out on other graphics cards.
- `UserConfigs/Laptops.conf` has the touchpad name of an ASUS laptop. `hyprctl devices` shows yours.
- `scripts/usb-reset.sh` points at one USB controller. Pass your own address as the first argument.

Git settings for one machine only can go in `~/.gitconfig.local`, and shell settings in `~/.zshrc.local`. Neither is tracked.

`hypr-base/.config/hypr/hyprland.conf` also has a key for [hyprwhspr](https://github.com/goodroot/hyprwhspr) speech-to-text. It does nothing if that is not installed.

## Main keys

| Key | Action |
| --- | --- |
| `Super + D` | App launcher |
| `Super + W` | Wallpaper menu with daily suggestions |
| `Super + E` / `Super + Shift + E` | File manager, tiled / floating |
| `` Super + ` `` | Drop-in terminal |
| `Super + Shift + D` | Terminal and browser layout |
| `Super + Alt + N` | Restart notifications |
| `Super + Shift + K` | Search all keybinds |

## Uninstall

```bash
cd ~/dotfiles && stow -D zsh starship tmux nvim git alacritty hypr hypr-base waybar rofi
```

Your earlier files are in `~/.dotfiles-backup`.

## Licence

[GPL-3.0](LICENSE), the same as the Hyprland and prompt files it builds on. The Neovim files from kickstart.nvim are MIT.
