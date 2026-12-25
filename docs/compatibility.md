# Compatibility and runtime requirements

DexFlux is an add-on for an already working Arch Linux + Hyprland desktop. It
does not install or configure the operating system.

## Core installer

The installer is Bash-based and uses standard GNU/Linux utilities:

- Bash 4.4 or newer.
- GNU `install`, `realpath`, `stat`, `mktemp`, `find`, `head`, and
  `sed` (GNU coreutils/findutils).
- `tar` and `sha256sum` (GNU tar and coreutils).
- `flock` (util-linux) to serialize DexFlux install, restore, and uninstall
  transactions.

Python-based tests use Python 3.10 or newer and only the standard library.
The CI workflow currently exercises Python 3.12.

## XDG paths

The installer honours absolute XDG directory overrides:

- `XDG_DATA_HOME` — installed modules, default `~/.local/share`.
- `XDG_STATE_HOME` — backups and installed integrity records, default
  `~/.local/state`.
- `XDG_CONFIG_HOME` — optional CLI config, default `~/.config`.
- `XDG_CACHE_HOME` — reserved for future cache data, default `~/.cache`.

A relative XDG value is ignored and the standard user-home default is used.
The module and backup directories must be on the same filesystem so rename
operations remain atomic; if they are on different filesystems, mutating
commands stop instead of silently falling back to a copy-and-delete move.

## Desktop integrations

- The migrated active Lua configuration targets the Hyprland 0.55+ Lua API;
  older Hyprland releases are not certified by this repository.
- Awww cache discovery is directory-layout aware, but real-world validation
  against every Awww release and multi-monitor setup is still outstanding.
- Quickshell, CAVA, Rofi, Wallust, HyprTools, and the many optional personal
  scripts have additional module-specific requirements. Each module README is
  the source of truth for those dependencies.

## Validation status

The full CI test suite is the automated baseline. It is not a substitute for a
clean Arch Linux install test or a desktop smoke test with the target GPU,
Hyprland, Awww, Rofi, Quickshell, and user services. Those remain release gates.
