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

~/.local/share/dexflux/modules/quickshell/quickshell.sh doctor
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
  `toggle()` function. Use
  `~/.local/share/dexflux/modules/quickshell/quickshell.sh ipc spectrum toggle`
  to target the named DexFlux instance explicitly instead of whichever default
  Quickshell config happens to be active.
- When the optional `hyprland-config` module is used, its Lua config registers
  `SUPER + A` and `SUPER + SHIFT + V` only when the DexFlux Quickshell link
  exists. Both shortcuts call the scoped IPC helper; they never target the
  legacy default Quickshell configuration.

- The visualizer is instantiated per display. Each instance reads a palette
  named for its own monitor, so displays can use different wallpaper colors.
- A small background refresh process checks the read-only Awww provider every
  five seconds. Wallust is invoked only when a monitor's wallpaper changes.
  File watching applies newly generated palettes live without restarting
  Quickshell.
- If Wallust is unavailable, a wallpaper is missing, or extraction fails, the
  visualizer uses its built-in fallback colors.
- Additional overview actions are registered as Quickshell global shortcuts.
  Bind them through the user's existing Hyprland configuration if they are to
  be used. The Quickshell module does not edit Hyprland configuration itself.
- Wallpaper search actions call the existing
  `$XDG_CONFIG_HOME/hypr/UserScripts/WallpaperSelect.sh` using argument arrays.
  Those actions remain optional and do not ship or replace that script.

## Dependencies

Required by the included shell configuration: Quickshell (`qs`), Hyprland
(`hyprctl`), `jq`, `cava`, and the `Qt5Compat.GraphicalEffects` QML
module. On Arch Linux, the QML module is provided by `qt6-5compat`. The CAVA
configuration is bundled at `modules/spectrum/cava.conf`; it does not depend
on a personal CAVA config file.

Run `~/.local/share/dexflux/modules/quickshell/quickshell.sh doctor` to check
the required commands and QML import, then see which optional feature
dependencies are available. The command reports missing dependencies but does
not install packages or change the system.

Optional integrations used only when their features are invoked:

- `cliphist` and `wl-clipboard` (`wl-paste` and `wl-copy`) for clipboard
  history, image previews, emoji insertion, and copying calculation results;
- a compact built-in emoji catalog for emoji search (no external package required);
- `qalc` for calculator results;
- `foot` as the default terminal and `zsh` as its command shell (change
  `apps.terminal` and `apps.shell` in the writable config as needed);
- `pacman` for the package lookup fallback in SearchWidget;
- `notify-send` for configuration reload notifications;
- `WallpaperSelect.sh` in the existing Hyprland UserScripts path for the
  `img`, `dark`, `light`, and `accentcolor` search actions.

Optional integrations are deliberately non-blocking: emoji search uses a
built-in catalog; calculator results require `qalc`; package lookup requires
`pacman` and the configured terminal/shell; wallpaper colors use the installed
`wallpaper-sync` helper plus `python3` and `wallust`; notifications require
`notify-send`; and wallpaper actions require the user's existing
`WallpaperSelect.sh`. Missing optional tools disable only their associated
feature.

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
- The Quickshell module itself does not alter systemd services, Hyprland binds,
  startup entries, themes, or other user configuration. The separate opt-in
  `hyprland-config` module provides guarded startup and the two scoped
  Quickshell shortcuts described above.
- No command-line dependencies or system packages are automatically installed.

## Third-party code

- `modules/common/functions/levendist.js` is derived from
  `koeqaife/hyprland-material-you` and retains GPL-3.0; see
  `licenses/GPL-3.0.txt`.
- `modules/common/functions/fuzzysort.js` is a compact, original matcher
  implementing the small `prepare()` / `go()` API needed by this integration.

The repository-level MIT license does not replace these file-level terms.
