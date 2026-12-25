# Quickshell Integration

An opt-in Quickshell configuration containing the overview/search UI and the
CAVA spectrum visualizer supplied in the source archive. It is installed as a
separate named Quickshell configuration and does not replace the user's
existing default Quickshell configuration.

## Install and enable

~~~bash
./install.sh check quickshell
./install.sh install --module quickshell --dry-run
./install.sh install --module quickshell

~/.local/share/dexflux/modules/quickshell/quickshell.sh link --dry-run
~/.local/share/dexflux/modules/quickshell/quickshell.sh link
~/.local/share/dexflux/modules/quickshell/quickshell.sh launch
~~~

The link helper creates only:

`$XDG_CONFIG_HOME/quickshell/dexflux`

It points to DexFlux's installed Quickshell payload. If that path already
contains a file, directory, or unrelated symlink, the helper refuses to replace
it. It also copies the starter config, without overwriting an existing file,
to `$XDG_CONFIG_HOME/dexflux/quickshell/config.json`. This writable settings
file and generated palette files are deliberately kept outside the installed
module tree so user changes survive module updates.

The helper never rewrites the default Quickshell configuration. Remove only
the DexFlux-owned link with:

~~~bash
~/.local/share/dexflux/modules/quickshell/quickshell.sh unlink --dry-run
~/.local/share/dexflux/modules/quickshell/quickshell.sh unlink
~~~

Unlinking does not delete user settings, generated palettes, or clipboard
cache data. Use `status` to inspect the link without changing anything.

## Features and keybinds

- Overview panel and application search are loaded by `shell.qml`.
- The spectrum visualizer registers the Quickshell IPC target `spectrum` and a
  `toggle()` function. The existing Hyprland shortcut can call it with
  `qs ipc call spectrum toggle`; DexFlux does not install or change keybinds.
- The visualizer is instantiated per display. Each instance reads a palette
  named for its own monitor, so displays can use different wallpaper colors.
- A small background refresh process checks the read-only Awww provider every
  five seconds. Wallust is invoked only when a monitor's wallpaper changes.
  File watching applies newly generated palettes live without restarting
  Quickshell.
- If Wallust is unavailable, a wallpaper is missing, or extraction fails, the
  visualizer uses its built-in fallback colors.
- Existing overview shortcuts are registered as Quickshell global shortcuts.
  Bind them through the user's existing Hyprland configuration if they are to
  be used. No keybinds are installed automatically.
- Wallpaper search actions call the existing
  `$XDG_CONFIG_HOME/hypr/UserScripts/WallpaperSelect.sh` using argument arrays.
  Those actions remain optional and do not ship or replace that script.

## Dependencies

Required by the included shell configuration: Quickshell (`qs`), Hyprland
(`hyprctl`), `jq`, and `cava`. The CAVA configuration is bundled at
`modules/spectrum/cava.conf`; it does not depend on a personal CAVA config file.
Per-monitor wallpaper colors additionally use the optional `wallust` command
from the `wallpaper-sync` module; it is not installed automatically.

Optional integrations used only when their features are invoked:

- `cliphist` and `wl-clipboard` for clipboard search and image previews;
- a compact built-in emoji catalog for emoji search (no external package required);
- `qalc` for calculator results;
- `foot` as the default terminal and `zsh` as its command shell (change
  `apps.terminal` and `apps.shell` in the writable config as needed);
- `pacman` for the package lookup fallback in SearchWidget;
- `notify-send` for configuration reload notifications;
- `WallpaperSelect.sh` in the existing Hyprland UserScripts path for the
  `img`, `dark`, `light`, and `accentcolor` search actions.

The `Qt5Compat.GraphicalEffects` QML import also requires the Qt 6 5-compat
module supplied by Arch's `qt6-5compat` package. DexFlux does not install
packages automatically.

`HyprlandKeybinds.qml` is retained as an optional integration but disabled by
default. It requires a compatible user-provided keybind parser and paths;
DexFlux does not ship or install one.

## Configuration and generated state

The writable runtime config is
`$XDG_CONFIG_HOME/dexflux/quickshell/config.json` (normally
`~/.config/dexflux/quickshell/config.json`). Edit `apps.terminal`,
`apps.shell`, and the `search` options there. The helper copies the starter
config only when no user config exists.

Per-monitor palette files are generated under
`$XDG_CACHE_HOME/dexflux/wallpaper-palettes/` (normally
`~/.cache/dexflux/wallpaper-palettes/`). Quickshell reads them independently
for each screen and watches for updates. The existing global
`~/.config/quickshell/qml_color.json` remains available to the separate
MaterialThemeLoader; the spectrum visualizer no longer uses it as a shared
palette source.

Clipboard image previews are cached under
`$XDG_CACHE_HOME/dexflux/quickshell/cliphist`.

## Safety and scope

- The module installer copies source files into
  `~/.local/share/dexflux/modules/quickshell/` only.
- Enabling creates one named-config symlink and, only when absent, one starter
  user config file outside the module payload.
- The helper never overwrites an existing config path and removes only the
  exact symlink that resolves to this module's source directory.
- Unlinking leaves user settings, generated palettes, and caches untouched.
- No systemd services, Hyprland binds, startup entries, themes, or other user
  configuration are installed automatically.
- No command-line dependencies are automatically installed.

## Third-party code

- `modules/common/functions/levendist.js` is derived from
  `koeqaife/hyprland-material-you` and retains GPL-3.0; see
  `licenses/GPL-3.0.txt`.
- `modules/common/functions/fuzzysort.js` is a compact, original matcher
  implementing the small `prepare()` / `go()` API needed by this integration.

The repository-level MIT license does not replace these file-level terms.
