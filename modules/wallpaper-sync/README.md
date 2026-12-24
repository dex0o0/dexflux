# Wallpaper Sync

Resolves the currently displayed wallpaper from Awww's versioned cache and
publishes a stable, user-local symlink for other tools.

## Install

~~~bash
./install.sh check wallpaper-sync
./install.sh install --module wallpaper-sync --dry-run
./install.sh install --module wallpaper-sync
~~~

The installed command is:

`~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh`

## Usage

~~~bash
# Resolve the focused monitor and publish its wallpaper path
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh

# Resolve without writing anything
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --dry-run

# Also refresh colors using the existing Wallust templates
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --wallust

# Select a monitor explicitly
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --monitor eDP-1
~~~

The output symlink is
`$XDG_STATE_HOME/dexflux/wallpaper/current` (or
`~/.local/state/dexflux/wallpaper/current` when `XDG_STATE_HOME` is unset).
Point your own Rofi preview or wallpaper-effects script at this path manually.
DexFlux does not rewrite those configurations or add a keybind.

## Behavior and safety

- Finds the matching monitor cache file in any Awww version directory and
  chooses the newest matching entry. It does not hard-code a version such as
  `0.12.1`.
- Reads the wallpaper path from Awww's cache; it does not invoke Awww to change
  the wallpaper.
- Replaces only its own `current` symlink. A regular file at that destination
  is preserved and causes an error.
- Refuses symlinked state-directory components and never writes to the Awww
  cache or existing Hyprland/Rofi configuration.
- `--wallust` is optional and explicit because Wallust may regenerate files
  from the templates already configured on the system.
- Does not install packages, create keybinds, restart Waybar, or start services.

Required commands: `awww`, `hyprctl`, `jq`, `strings`, `rg`, and
`realpath`. Wallust is required only when `--wallust` is selected.
