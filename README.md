# DexFlux

A modular, hardware-conscious enhancement layer for an existing Arch Linux +
Hyprland desktop.

DexFlux takes useful ideas from HyprFlux v2.0.0 and the personal
`my_hyprflux` configuration, but it is **not** a distribution installer and
does not replace an existing desktop configuration.

## Current status

Implemented opt-in modules:

- **sleep-manager** — policy-aware Suspend/Hibernate request helper.
- **waybar-updates** — read-only official repository update status for Waybar.
- **remind-rofi** — optional Rofi front-end for the HyprTools reminder CLI.
- **rofi-config** — 24 opt-in Rasi themes and menu layouts; it does not replace the active Rofi config.
- **hyprtools** — pinned-source builder for the user's Rust desktop utilities.
- **wallpaper-sync** — version-independent Awww cache discovery and a stable
  wallpaper path for optional Wallust or personal integrations.
- **personal-scripts** — a compatibility collection of 76 active scripts from
  the personal HyprFlux setup, with high-risk/platform-specific helpers kept
  non-executable for manual review.
- **quickshell** — an opt-in overview, application search, and CAVA spectrum
  configuration with a separate named config and safe link/unlink helper.

The project is in early development. New modules are added independently and
remain opt-in.

## Design principles

- **Additive:** never rewrite existing Hyprland, Waybar, Rofi, SwayNC, wlogout,
  startup, monitor, or workspace configuration automatically.
- **Modular:** install one selected feature at a time.
- **Reversible:** keep a backup before replacing a previously installed DexFlux
  module and refuse to overwrite post-install user edits during restore unless
  `--force` is explicitly provided.
- **Hardware-conscious:** never assume GPU, monitor, swap, resume, or power
  capabilities.
- **Auditable:** provide checks, dry-run mode, tests, and readable scripts.
- **User-local:** install module files only under
  `~/.local/share/dexflux/modules/`.

## Installer

~~~bash
./install.sh list
./install.sh check sleep-manager
./install.sh install --module sleep-manager --dry-run
./install.sh install --module sleep-manager
./install.sh restore latest --dry-run
~~~

The installer does not use sudo and refuses to run as root. It does not install
packages, update the system, install or replace graphics drivers, edit kernel
arguments, create swap, rebuild initramfs, or change system-wide policy.

### Installer safety

The module manifest is an explicit allowlist: only listed regular files are
staged and installed. Manifest paths must be relative, unique, and free of
symlinked parent directories. Permission modes are restricted to ordinary
read/write/execute bits; setuid, setgid, and sticky bits are rejected.

Backup metadata is validated before restore. Restore refuses symlinked backup
directories and symlinked `previous` payloads, checks whether the installed
module changed, and stages the current installation so a failed replacement
can be rolled back.

## HyprTools integration

The `hyprtools` module fetches a pinned commit from
[the separate HyprTools source repository](https://github.com/dex0o0/hyprtools),
verifies the source revision, and builds the Rofi Search, Brightness Control,
and Remind binaries from Rust source. It does not package the opaque ELF files
stored in the personal dotfiles repository.

Install the wrapper, inspect the build plan, then explicitly build/install:

~~~bash
./install.sh install --module hyprtools
~/.local/share/dexflux/modules/hyprtools/hyprtools.sh install --dry-run
~/.local/share/dexflux/modules/hyprtools/hyprtools.sh install
~~~

Existing binaries and Rofi themes are preserved by default. Replacing existing
binaries requires `--force` and creates backups. The Remind systemd user service
is not enabled unless explicitly requested with `--enable-service`.

## Wallpaper integration

The `wallpaper-sync` module reads the currently focused monitor's Awww cache,
detects the cache version from the directory layout, and publishes a stable
symlink under `~/.local/state/dexflux/wallpaper/current`. Wallust refresh is
available only through the explicit `--wallust` option. It does not change the
wallpaper, modify startup behavior, or rewrite Rofi/Hyprland configuration.

~~~bash
./install.sh install --module wallpaper-sync
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --dry-run
~/.local/share/dexflux/modules/wallpaper-sync/wallpaper-sync.sh --wallust
~~~

## Personal script collection

The `personal-scripts` module ports the active script files from the private
`my_hyprflux` configuration into DexFlux's own module namespace.

~~~bash
./install.sh check personal-scripts
./install.sh install --module personal-scripts --dry-run
./install.sh install --module personal-scripts
~~~

Files are installed under
`~/.local/share/dexflux/modules/personal-scripts/`, preserving the original
`scripts/`, `UserScripts/`, and Hyprlock helper folders where practical.
This is an independent copy: it does not move or delete the originals, change
existing keybinds, create startup entries, or rewrite any desktop configuration.

A small set of scripts that update the OS or another dotfiles project, assume a
specific disk device, target NixOS, or duplicate an existing DexFlux module are
stored under `manual-only/` with mode `0644`. They are retained for reference
but are not ordinary executable tools. Optional dependencies are documented
in the module README and are not installed automatically.

Some imported files have their own upstream license terms. JaKooLit-derived
files remain GPL-3.0, and the ArchWiki wallpaper-rotation example retains its
CC BY-SA 4.0 attribution. These terms are documented in the module notices;
the repository's MIT license does not override them.

## Quickshell integration

The quickshell module packages the supplied Quickshell tree as a separately
named configuration. It includes the overview/search interface and the CAVA
spectrum visualizer without replacing the default Quickshell config or editing
Hyprland keybinds.

~~~bash
./install.sh check quickshell
./install.sh install --module quickshell --dry-run
./install.sh install --module quickshell
~/.local/share/dexflux/modules/quickshell/quickshell.sh link --dry-run
~/.local/share/dexflux/modules/quickshell/quickshell.sh link
~/.local/share/dexflux/modules/quickshell/quickshell.sh launch
~~~

The helper creates a named config link at ~/.config/quickshell/dexflux and
copies a starter settings file to ~/.config/dexflux/quickshell/config.json only
when that file is absent. User settings and generated state are outside the
install tree. The visualizer reads the existing generated qml_color.json
palette when present; the generated file and personal assets are not bundled.
Per-monitor wallpaper palettes remain a follow-up to the multi-monitor
Wallpaper Provider. See the [Quickshell module guide](modules/quickshell/README.md)
for dependencies, optional integrations, IPC, license notices, and safe unlinking.
## Rofi configuration

The `rofi-config` module packages the supplied Rofi theme collection,
including the main launcher, search, brightness, wallpaper, monitor, animation,
Waybar, and reminder themes. Theme imports are relative so the files work from
the module directory without copying them into `~/.config/rofi`.

~~~bash
./install.sh check rofi-config
./install.sh install --module rofi-config --dry-run
./install.sh install --module rofi-config
~~~

Use the installed main theme:

~~~bash
ROFI_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/dexflux/modules/rofi-config"
rofi -config "$ROFI_DIR/config.rasi" -show drun
~~~

A specific theme can be selected with `-theme`, for example
`"$ROFI_DIR/config-brightness.rasi"`. The module does not set a default
theme, change Hyprland keybindings, or edit `~/.config/rofi`.
See [the Rofi module guide](modules/rofi-config/README.md) and
[the configuration audit](docs/rofi-config-audit.md) for details.

## Compatibility notes

The inspected personal configuration uses the Hyprland Lua API, Foot, Thunar,
Neovim, Quickshell, Awww, and nwg-displays-managed monitor/workspace files.
DexFlux keeps these existing choices and workflows intact. It does not ship
private profile images, backup copies, generated wallpapers, or personal
keybinds. The personal script collection is installed only in DexFlux's own
module directory and does not replace the original scripts.

See [the personal configuration audit](docs/my-hyprflux-audit.md) and
[the HyprFlux v2.0.0 audit](docs/upstream-audit.md).

## Roadmap

The implementation plan, phase exit criteria, outstanding work, and development
workflow are tracked in [`todo.md`](todo.md).

## Development

Run tests with:

~~~
bash tests/run.sh
~~~

Each module has its own README with install and manual integration notes.
The reminder UI needs the `remind` CLI built by the optional HyprTools module.
No keybind, theme, or startup service is applied automatically.

## Credits

Inspired by [HyprFlux](https://github.com/ahmad9059/HyprFlux) by ahmad9059.
The HyprTools builder uses the separate MIT-licensed
[HyprTools](https://github.com/dex0o0/hyprtools) source repository at a pinned
revision. Adapted components retain upstream attribution; see [NOTICE.md](NOTICE.md),
the module-specific license notices, and [LICENSE](LICENSE).
