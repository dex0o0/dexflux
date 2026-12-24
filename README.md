# DexFlux

A modular, hardware-conscious enhancement layer for an existing Arch Linux +
Hyprland desktop.

DexFlux takes useful ideas from HyprFlux v2.0.0 and the personal
`my_hyprflux` configuration, but it is **not** a distribution installer and
does not replace an existing desktop configuration.

## Current status

<details>
<summary>Implemented modules</summary>

- **sleep-manager** — policy-aware Suspend/Hibernate request helper.
- **waybar-updates** — read-only official repository update status for Waybar.
- **remind-rofi** — optional Rofi front-end for a separately installed reminder CLI.

</details>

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

## Compatibility notes

The inspected personal configuration uses the Hyprland Lua API, Foot, Thunar,
Neovim, Quickshell, and nwg-displays-managed monitor/workspace files. DexFlux
keeps these existing choices and workflows intact. It does not ship private
profile images, backup copies, generated wallpapers, or personal keybinds.

See [the personal configuration audit](docs/my-hyprflux-audit.md) and
[the HyprFlux v2.0.0 audit](docs/upstream-audit.md).

## Development

Run tests with:

~~~bash
bash tests/run.sh
~~~

Each module has its own README with install and manual integration notes. The reminder module expects the user's existing `~/.local/bin/remind` executable; DexFlux does not install that separate tool.
Integrations are intentionally not applied by the installer.

## Credits

Inspired by [HyprFlux](https://github.com/ahmad9059/HyprFlux) by ahmad9059.
Adapted components retain upstream MIT attribution; see [NOTICE.md](NOTICE.md)
and [LICENSE](LICENSE).
