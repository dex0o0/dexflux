# Personal Hyprland Scripts

This optional module ports the active executable helpers from the private
`dex0o0/my_hyprflux` configuration at source commit
`8090be4360433b354a6aa4746bb311fdc4d77c8b`.

It contains **77 scripts** from `scripts/`, `UserScripts/`, one Hyprlock
metadata helper, and the initial-boot helper. It also includes two prebuilt
ELF helpers from the private source repository: `scripts/brightness-control`
and `scripts/rofi-search`. These binaries are copied as-is; their source code
is not included and they are not rebuilt by DexFlux.

## Install

~~~bash
./install.sh check personal-scripts
./install.sh install --module personal-scripts --dry-run
./install.sh install --module personal-scripts
~~~

Installed files live under:

~~~text
~/.local/share/dexflux/modules/personal-scripts/
~~~

The original folder names are preserved where practical. DexFlux does not
rewrite any keybind, startup entry, Rofi/Waybar/Quickshell config, or existing
`~/.config/hypr/scripts` directory. Existing scripts in the personal config
continue to work as before; this module is an independently managed copy.

## Safety and portability

- Installing this module only copies files. It does not run scripts, enable
  services, install dependencies, change permissions outside its module, or
  alter desktop configuration.
- Review a script before running it. Several helpers change monitor, audio,
  network-radio, theme, power, clipboard, or wallpaper state.
- Optional dependencies are intentionally not a single hard requirement:
  each script has different requirements. Common tools include Hyprland
  (`hyprctl`), Python 3, Rofi, jq, Waybar, SwayNC, wlogout, cliphist,
  wl-clipboard, playerctl, brightnessctl, grim/slurp, ImageMagick, Awww,
  Wallust, tuned, tmuxifier, rclone, and Git. Missing programs are not
  installed automatically. Touchpad toggling queries Hyprland's live device
  list; set `HYPRFLUX_TOUCHPAD` to an exact device name only when automatic
  matching is insufficient.
- `manual-only/` contains scripts that are platform-specific, perform system
  maintenance, update a different dotfiles project, depend on a device path,
  or are superseded by an existing DexFlux module. They are installed
  non-executable (0644) for inspection; do not enable them blindly.
- `UserScripts/SyncBlog.sh` and `UserScripts/notes-ai` derive their defaults
  from `$HOME` and support environment overrides instead of retaining the old
  `/home/ahmad` paths.
- `UserScripts/WallpaperAutoChange.sh` is attributed to the ArchWiki
  Hyprland example and remains under CC BY-SA 4.0. See
  `NOTICE-CC-BY-SA-4.0.md`.
- Selected JaKooLit-derived files remain GPL-3.0; their license text is
  included as `licenses/GPL-3.0.txt`. The top-level DexFlux MIT license does
  not replace the per-file license terms.

## Manual-only files

- `manual-only/bootstrap/initial-boot.sh`: one-time HyprFlux bootstrap that
  changes desktop theme settings and creates a startup marker.
- `manual-only/system-maintenance/Distro_update.sh`: may run a package-manager
  upgrade with elevated privileges.
- `manual-only/upstream-updaters/`: updates HyprFlux or KooLs dots, not DexFlux.
- `manual-only/platform-nixos/`: NixOS-specific helpers.
- `manual-only/device-specific/mount.sh`: contains a disk-device/mountpoint
  assumption from the original setup.
- `manual-only/legacy-swww/`: Swww/Wallust helper; this configuration now
  uses Awww and DexFlux has a separate `wallpaper-sync` module.
- `manual-only/legacy-duplicate/remind-rofi.sh`: earlier reminder UI; prefer
  the maintained DexFlux `remind-rofi` module.

## Contents

- `scripts/`: desktop, Hyprland, Rofi, Waybar, audio, monitor, session,
  wallpaper, and touchpad helpers. The brightness and Rofi search helpers are
  prebuilt ELF executables copied from the private source repository.
- `UserScripts/`: personal productivity, Git, Obsidian, media, weather,
  wallpaper, power-profile, network-test, and synchronization helpers.
- `hyprlock/Scripts/songdetail.sh`: small player metadata helper.
- `manual-only/`: retained scripts that should not be treated as normal
  executable DexFlux tools.

These scripts are migrated as a compatibility collection. They are not yet
rewritten into native DexFlux subcommands or normalized to the XDG directory
specification; that work can happen incrementally without changing the
original behavior unexpectedly.
