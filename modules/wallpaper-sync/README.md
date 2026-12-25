# Wallpaper Sync

Resolves the active Awww wallpaper and publishes the legacy focused-monitor
symlink for other tools. The module also includes a read-only, multi-monitor
JSON provider and an optional per-monitor Wallust palette generator.

## Install

~~~bash
./install.sh check wallpaper-sync
./install.sh install --module wallpaper-sync --dry-run
./install.sh install --module wallpaper-sync
~~~

Installed commands:

- `~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh`
- `~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh`
- `~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-palette.py`

## Multi-monitor provider

The provider reads Awww's supported `awww query -j` output. It does not
inspect Awww's private cache files and never changes the active wallpaper.

~~~bash
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh --pretty
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh --monitor eDP-1
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh --check
~~~

Each monitor is represented independently with its name, dimensions, scale,
wallpaper path, and availability. A monitor with no assigned image has a null
`wallpaper` and `available: false`. The provider validates the response
shape, rejects duplicate monitor names and invalid paths, and returns a
non-zero exit status for malformed data or an unknown requested monitor.
`--check` additionally fails if a wallpaper file is missing or unreadable.

## Per-monitor palette generation

The palette helper reads the provider output and generates a separate JSON
palette for each available monitor using Wallust 3.x. It writes only to
`$XDG_CACHE_HOME/dexflux/wallpaper-palettes/` (normally
`~/.cache/dexflux/wallpaper-palettes/`), with one file per monitor name.

~~~bash
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-palette.py --refresh
~~~

The helper uses a private temporary Wallust config and template for each
extraction. It disables Wallust hooks and terminal escape sequences, does not
read or overwrite the user's Wallust config/templates, and caches results
against the wallpaper path, modification time, and size. A changed wallpaper
is reprocessed; an unavailable image or failed extraction removes the stale
generated palette so Quickshell falls back to its built-in colors. Wallust is
optional and is not installed automatically.

## Legacy wallpaper sync

~~~bash
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --dry-run
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --wallust
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --monitor eDP-1
~~~

The legacy output symlink remains
`$XDG_STATE_HOME/dexflux/wallpaper/current` (or
`~/.local/state/dexflux/wallpaper/current`). Existing integrations using
this path remain compatible.

## Behavior and safety

- The provider is read-only and uses Awww's public JSON query interface.
- The palette helper writes only its own cache files and uses atomic replacement.
- Wallust hooks, terminal sequences, user templates, and user configuration are
  not invoked or modified.
- The legacy helper retains its existing behavior and safety checks.
- No packages, drivers, system files, desktop configs, keybinds, or services
  are changed automatically.

Required commands for wallpaper sync: `awww`, `hyprctl`, `jq`,
`strings`, `rg`, `realpath`, and `python3`. Wallust is optional.
