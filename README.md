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
- **hyprtools** — pinned-source builder for the user's Rust desktop utilities.
- **wallpaper-sync** — version-independent Awww cache discovery and a stable
  wallpaper path for optional Wallust or personal integrations.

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

## Compatibility notes

The inspected personal configuration uses the Hyprland Lua API, Foot, Thunar,
Neovim, Quickshell, Awww, and nwg-displays-managed monitor/workspace files.
DexFlux keeps these existing choices and workflows intact. It does not ship
private profile images, backup copies, generated wallpapers, or personal
keybinds.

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
revision. Adapted components retain upstream attribution; see [NOTICE.md](NOTICE.md)
and [LICENSE](LICENSE).
