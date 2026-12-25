# DexFlux

A modular, hardware-conscious enhancement layer for an existing Arch Linux +
Hyprland desktop.

DexFlux takes useful ideas from HyprFlux v2.0.0 and the personal
`my_hyprflux` configuration, but it is **not** a distribution installer and
does not replace an existing desktop configuration.

## Current status

Implemented opt-in modules (9):

- **hyprland-config** — migrated Lua and legacy Hyprlang configuration,
  animation presets, and monitor/workspace snapshots from the personal
  HyprFlux setup. A small set of audited corrections is documented separately;
  nothing is linked into the active Hyprland configuration automatically.
- **personal-scripts** — a compatibility collection of personal desktop
  helpers. Platform-specific, system-maintenance, and superseded helpers are
  separated under `manual-only/` for inspection.
- **quickshell** — the optional overview, application search, and CAVA spectrum
  configuration, installed under a separate named Quickshell config.
- **rofi-config** — 24 Rasi themes and menu layouts, including the redesigned
  calculator theme. It does not replace the active Rofi configuration.
- **hyprtools** — pinned-source builder for the separate Rust desktop utilities
  (Rofi Search, Brightness Control, and Remind).
- **remind-rofi** — optional Rofi front-end for the separately built Remind CLI.
- **sleep-manager** — policy-aware Suspend/Hibernate request helper.
- **wallpaper-sync** — version-independent Awww discovery, a stable user-local
  wallpaper path, a multi-monitor provider, and isolated optional Wallust palettes.
- **waybar-updates** — read-only official repository update status for Waybar.

All nine modules remain opt-in: install them individually or explicitly run the
batch installer. **PRs #1–#20 are merged into `master`.** Recent milestones
include Core Foundation hardening (PR [#13](https://github.com/dex0o0/dexflux/pull/13)),
managed-vs-external integration detection (PRs [#14](https://github.com/dex0o0/dexflux/pull/14)
and [#15](https://github.com/dex0o0/dexflux/pull/15)), the read-only multi-monitor
Awww provider and per-monitor Quickshell palettes (PRs
[#16](https://github.com/dex0o0/dexflux/pull/16) and
[#17](https://github.com/dex0o0/dexflux/pull/17)), named-config path/startup fixes
and scoped Quickshell IPC/dependency diagnostics (PRs
[#18](https://github.com/dex0o0/dexflux/pull/18) and
[#19](https://github.com/dex0o0/dexflux/pull/19)), and the `install --all`
command (PR [#20](https://github.com/dex0o0/dexflux/pull/20)).

The complete PR #20 CI run passed on Ubuntu, clean Arch Linux, and the quality
job in [CI run #51783299516](https://github.com/dex0o0/dexflux/actions/runs/51783299516).
The maintainer also tested the full nine-module installation on the maintained
Arch/Hyprland desktop; no problems have been observed so far. Remaining
desktop-specific checks are tracked in [`todo.md`](todo.md).

## Design principles

- **Additive:** never rewrite existing Hyprland, Waybar, Rofi, SwayNC, wlogout,
  startup, monitor, or workspace configuration automatically.
- **Modular:** install one selected feature at a time or preflight/install all modules with one command.
- **Reversible:** keep a backup before replacing a previously installed DexFlux
  module, detect post-install changes, and require explicit `--force` before
  replacing a modified installation during restore or uninstall.
- **Hardware-conscious:** never assume GPU, monitor, swap, resume, or power
  capabilities.
- **Auditable:** provide checks, dry-run mode, tests, and readable scripts.
- **User-local:** install module files only under
  `${XDG_DATA_HOME:-$HOME/.local/share}/dexflux/modules/`.

## Installer

~~~bash
./install.sh list
./install.sh list --json
./install.sh check sleep-manager
./install.sh check sleep-manager --json
./install.sh doctor
./install.sh doctor --json
./install.sh install --module sleep-manager --dry-run
./install.sh install --module sleep-manager
./install.sh install --all --dry-run
./install.sh install --all
./install.sh uninstall --module sleep-manager --dry-run
./install.sh restore latest --dry-run
~~~

The `install --all` command validates every module manifest and its command
requirements before changing anything, then installs modules in deterministic
name order under one installer lock. Each module receives its own backup.
If a module fails during activation, already completed modules remain
installed and their backups are retained for individual restore; the batch is
not an all-or-nothing transaction. Use `--dry-run` to inspect the complete
batch without creating backups or changing files.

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
can be rolled back. Uninstall moves the complete module into a recoverable
backup and refuses untracked or modified installs unless `--force` is explicit.
A SHA-256 installed-state record lets `doctor` and uninstall detect edits after
installation. DexFlux serializes its own install/restore/uninstall operations
with `flock` and requires module data and backup state to share a filesystem so
activation and rollback use atomic renames.

### XDG paths and configuration

The CLI honours absolute `XDG_DATA_HOME`, `XDG_STATE_HOME`, `XDG_CONFIG_HOME`,
and `XDG_CACHE_HOME` values. Relative values fall back to the standard
per-user defaults. Backups and installed-integrity records live under
`$XDG_STATE_HOME/dexflux/`; optional CLI settings live at
`$XDG_CONFIG_HOME/dexflux/config`. The installer never creates or rewrites the
configuration file. See [`docs/config.example`](docs/config.example), the
[CLI contract](docs/cli-contract.md), and [compatibility notes](docs/compatibility.md).

`doctor` is read-only. It checks core command availability, XDG path safety,
the optional CLI config, repository module manifests and payloads, module
requirements, and managed-install integrity. It also reports narrowly
recognized external desktop integrations separately from DexFlux-managed
packages, including the evidence paths; detection never installs or changes
anything. An external config does not imply the complete module is installed.
Machine-readable `list --json`, `check --json`, and `doctor --json` use
schema version 1. See the [CLI contract](docs/cli-contract.md) for status
semantics and the supported detection paths.

See the [module manifest specification](docs/module-manifest.md) and
[installer trust model](docs/installer-threat-model.md) for path validation,
recovery boundaries, and explicit threat-model limitations.

## HyprTools integration

The `hyprtools` module fetches a pinned commit from
[the separate HyprTools source repository](https://github.com/dex0o0/hyprtools),
verifies the source revision, and builds the Rofi Search, Brightness Control,
and Remind binaries from Rust source. It does not package the opaque ELF files
stored in the personal dotfiles repository.

Install the wrapper, inspect the build plan, then explicitly build/install:

~~~bash
./install.sh install --module hyprtools
"${XDG_DATA_HOME:-$HOME/.local/share}/dexflux/modules/hyprtools/hyprtools.sh" install --dry-run
"${XDG_DATA_HOME:-$HOME/.local/share}/dexflux/modules/hyprtools/hyprtools.sh" install
~~~

Existing binaries and Rofi themes are preserved by default. Replacing existing
binaries requires `--force` and creates backups. The Remind systemd user service
is not enabled unless explicitly requested with `--enable-service`.

## Wallpaper integration

The `wallpaper-sync` module reads Awww's public JSON provider for per-monitor
wallpaper information and retains the legacy focused-monitor cache symlink
under `$XDG_STATE_HOME/dexflux/wallpaper/current` (default:
`~/.local/state/dexflux/wallpaper/current`). Its palette helper can generate
separate Wallust palettes under the user cache without reading or modifying
the user's Wallust config, templates, or hooks. The legacy `--wallust` option
remains explicit. Neither helper changes the wallpaper, startup behavior, or
Rofi/Hyprland configuration.

~~~bash
./install.sh install --module wallpaper-sync
MODULE_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/dexflux/modules"
"$MODULE_HOME/wallpaper-sync/wallpaper-sync.sh" --dry-run
"$MODULE_HOME/wallpaper-sync/wallpaper-sync.sh" --wallust
~~~

## Hyprland configuration migration

The `hyprland-config` module packages the personal Lua and legacy Hyprlang
configuration, animation presets, and monitor/workspace snapshots as an
opt-in source collection.

~~~bash
./install.sh check hyprland-config
./install.sh install --module hyprland-config --dry-run
./install.sh install --module hyprland-config
~~~

Files are kept under
`$XDG_DATA_HOME/dexflux/modules/hyprland-config/` (default:
`~/.local/share/dexflux/modules/hyprland-config/`). Installation does not
replace `~/.config/hypr`, select an active entrypoint, enable keybindings,
start services, or change monitor/workspace configuration. Review the
[Hyprland migration audit](docs/hyprland-config-audit.md) before manually
integrating any file; it records the limited fixes made during the migration
and the machine-specific settings that must not be treated as generic defaults.

## Personal script collection

The `personal-scripts` module ports the active script files from the private
`my_hyprflux` configuration into DexFlux's own module namespace.

~~~bash
./install.sh check personal-scripts
./install.sh install --module personal-scripts --dry-run
./install.sh install --module personal-scripts
~~~

Files are installed under
`$XDG_DATA_HOME/dexflux/modules/personal-scripts/` (default:
`~/.local/share/dexflux/modules/personal-scripts/`), preserving the original
`scripts/`, `UserScripts/`, and Hyprlock helper folders where practical.
This is an independent copy: it does not move or delete the originals, change
existing keybinds, create startup entries, or rewrite any desktop configuration.

A small set of scripts that update the OS or another dotfiles project, assume a
specific disk device, target NixOS, or duplicate an existing DexFlux module are
stored under `manual-only/` with mode `0644`. They are retained for reference
but are not ordinary executable tools. Optional dependencies are documented
in the module README and are not installed automatically.

The compatibility collection also contains the supplied prebuilt
`brightness-control` and `rofi-search` ELF helpers. They are copied as-is and
are not rebuilt by this module. For reproducible builds from auditable Rust
source, use the separate `hyprtools` module described above.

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
MODULE_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/dexflux/modules"
"$MODULE_HOME/quickshell/quickshell.sh" link --dry-run
"$MODULE_HOME/quickshell/quickshell.sh" link
"$MODULE_HOME/quickshell/quickshell.sh" launch
~~~

The helper creates a named config link at ~/.config/quickshell/dexflux and
copies a starter settings file to ~/.config/dexflux/quickshell/config.json only
when that file is absent. User settings and generated state are outside the
install tree. The visualizer reads an independent palette for each display, generated from
that monitor's active wallpaper by the optional Wallust integration. Palette
files are cached outside the installed module tree; the global
`qml_color.json` remains reserved for the separate MaterialThemeLoader.
The optional `hyprland-config` module contains guarded startup and keybind
integration: when the DexFlux named config is linked, its Quickshell shortcuts
use the scoped IPC helper rather than whichever default Quickshell config is
active. The Quickshell module itself does not edit live Hyprland configuration.
See the [Quickshell module guide](modules/quickshell/README.md) for
dependencies, optional integrations, IPC, license notices, and safe unlinking.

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
`"$ROFI_DIR/config-brightness.rasi"`. The calculator uses the optional
`rofi-calc` mode and Qalculate's `qalc` engine:

~~~bash
rofi -show calc -modi calc -no-show-match -no-sort \
  -theme "$ROFI_DIR/config-calc.rasi"
~~~

The module does not set a default theme, change Hyprland keybindings, or edit
`~/.config/rofi`. Its supplied theme colors remain static; the per-monitor
Wallpaper Provider and Quickshell palette integration do not currently
regenerate Rofi themes automatically. See [the Rofi module guide](modules/rofi-config/README.md)
and [the configuration audit](docs/rofi-config-audit.md) for details.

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

The implementation plan, phase exit criteria, outstanding work, and
development workflow are tracked in [`todo.md`](todo.md). Core Foundation,
the multi-monitor wallpaper provider, per-monitor Quickshell palettes, named
Quickshell startup/IPC integration, dependency diagnostics, and batch
installation are merged. Automated Ubuntu/Arch/quality CI is green, and the
full module installation has been exercised on the maintained desktop.
Remaining visual/provider validation is listed in the roadmap.

## Development

Run tests with:

~~~
bash tests/run.sh
~~~

CI runs the integration suite on Ubuntu and clean Arch Linux, plus ShellCheck
(error severity), `shfmt` on the core CLI, Ruff lint/format checks for maintained
Python sources, and mypy on the Waybar helper. The complete three-job run for
the latest batch-installer change passed in
[CI run #51783299516](https://github.com/dex0o0/dexflux/actions/runs/51783299516);
the Core Foundation checks also passed in
[CI run #51767234527](https://github.com/dex0o0/dexflux/actions/runs/51767234527).
The Rofi test suite includes static/regression checks; its real `-dump-theme`
parser check is skipped when Rofi is unavailable on the runner, so a real
Rofi parser/visual review remains an explicit desktop validation item. The
maintainer has already exercised the full module installation and the live
Quickshell setup on the maintained desktop.

Each module has its own README with install and manual integration notes.
The reminder UI needs the `remind` CLI built by the optional HyprTools module.
No keybind, theme, or startup service is applied automatically.

## Credits

Inspired by [HyprFlux](https://github.com/ahmad9059/HyprFlux) by ahmad9059.
The HyprTools builder uses the separate MIT-licensed
[HyprTools](https://github.com/dex0o0/hyprtools) source repository at a pinned
revision. Adapted components retain upstream attribution; see [NOTICE.md](NOTICE.md),
the module-specific license notices, and [LICENSE](LICENSE).
