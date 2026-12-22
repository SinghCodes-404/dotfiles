# Credits

Origins of the Hyprland, Neovim and prompt files were checked by comparing them with the full history of the projects below.

## Hyprland: JaKooLit's Hyprland-Dots

[github.com/JaKooLit/Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots), GPL-3.0.

**Scripts used unchanged:** `RainbowBorders.sh`, `RofiBeats.sh`, `RofiCalc.sh` (submitted there by [JosephArmas](https://github.com/JosephArmas)), `Tak0-Autodispatch.sh`, `Weather.py`, `Weather.sh`, `WeatherWrap.sh`, `ZshChangeTheme.sh`.

**Scripts changed here:**

- `WallpaperSelect.sh`: shows the daily suggestions, and picks the right file when two images share a name
- `WallpaperRandom.sh`: still images only, handles spaces in file names, records what was applied
- `WallpaperEffects.sh`, `WallpaperAutoChange.sh`: use `awww` instead of `swww`

**Base files changed here:** everything in `hypr-base`, `waybar` and `rofi`. The main changes are the move from `swww` to `awww`, a larger lock screen clock, a 12-hour clock in the bar, and the settings for my screens and graphics card. The lock screen design is credited there to [SherLock707](https://github.com/SherLock707).

**Settings:** the files in `UserConfigs` started from its templates. `UserAnimations.conf`, `Laptops.conf`, `LaptopDisplay.conf` and `WorkSpaceRules.conf` are unchanged. The animations in it are credited there to [mylinuxforwork/dotfiles](https://github.com/mylinuxforwork/dotfiles).

## Alacritty colours: Catppuccin

`catppuccin-frappe.toml` is from [catppuccin/alacritty](https://github.com/catppuccin/alacritty), MIT.

## Prompt: end-4's dots-hyprland

[github.com/end-4/dots-hyprland](https://github.com/end-4/dots-hyprland), GPL-3.0. `starship.toml` is an unchanged earlier version of its prompt. The terminal colour lines in `.zshrc` work with the colours it generates.

## Neovim: kickstart.nvim

[github.com/nvim-lua/kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim), MIT, licence kept in `nvim/.config/nvim/LICENSE.md`. `init.lua` is changed. The files in `lua/` and `doc/` are not.

## Downloaded by the installer, not stored here

- [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- [TPM](https://github.com/tmux-plugins/tpm) and the tmux plugins listed in `tmux.conf`
- [Catppuccin for tmux](https://github.com/catppuccin/tmux)

## Made for this setup

`WallpaperSuggest.sh`, `MonitorHotplugFix.sh`, `DevLayout.sh`, `copy-tools.zsh`, `install.sh` and everything in `scripts/`.

The repository is under the GPL-3.0, see [LICENSE](LICENSE). The kickstart.nvim files stay under MIT.
