# Wallpaper Sync

Resolves the active Awww wallpaper and publishes the legacy focused-monitor
symlink for other tools. The module also includes a read-only, multi-monitor
JSON provider for desktop integrations.

## Install

~~~bash
./install.sh check wallpaper-sync
./install.sh install --module wallpaper-sync --dry-run
./install.sh install --module wallpaper-sync
~~~

Installed commands:

- `~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh`
- `~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh`

## Multi-monitor provider

The provider reads Awww's supported `awww query -j` output. It does not
inspect Awww's private cache files and never changes the active wallpaper.

~~~bash
# Return all connected monitors as JSON
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh --pretty

# Return only one monitor
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh --monitor eDP-1

# Fail if any selected monitor has no readable wallpaper file
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-provider.sh --check
~~~

JSON schema v1:

~~~json
{
  "schema_version": 1,
  "provider": "awww",
  "monitor_count": 2,
  "monitors": [
    {
      "name": "eDP-1",
      "width": 1920,
      "height": 1080,
      "scale": 1,
      "wallpaper": "/absolute/path/to/wallpaper.png",
      "available": true
    }
  ]
}
~~~

Each monitor is represented independently. A monitor with no assigned image
has a null `wallpaper` and `available: false`. The provider validates the
response shape, rejects duplicate monitor names and invalid paths, and
returns a non-zero exit status for malformed data or an unknown requested
monitor. `--check` additionally fails if a wallpaper file is missing or
unreadable.

## Legacy wallpaper sync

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

The legacy output symlink remains
`$XDG_STATE_HOME/dexflux/wallpaper/current` (or
`~/.local/state/dexflux/wallpaper/current` when `XDG_STATE_HOME` is unset).
Existing integrations using this path remain compatible.

## Behavior and safety

- The provider uses Awww's public JSON query interface; it does not depend on
  versioned cache internals.
- Provider execution is read-only. It does not create state, symlinks,
  configuration files, keybinds, or services.
- The legacy helper retains its existing behavior and safety checks.
- A regular file at the legacy symlink destination is preserved and causes
  an error.
- Symlinked state-directory components are rejected.
- `--wallust` remains optional and explicit because Wallust may regenerate
  files from the templates already configured on the system.
- No packages, drivers, system files, or existing desktop configs are changed.

Required commands: `awww`, `hyprctl`, `jq`, `strings`, `rg`,
`realpath`, and `python3`. Wallust is required only when
`--wallust` is selected.
