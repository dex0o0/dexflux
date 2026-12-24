# DexFlux

A modular, hardware-conscious enhancement layer for existing Arch Linux + Hyprland installations.

DexFlux takes inspiration from useful HyprFlux desktop workflows, but it is **not** a distribution installer and does not replace an existing desktop configuration.

## Design principles

- Additive by default: never overwrite existing Hyprland, Waybar, Rofi, SwayNC, or wlogout configuration without explicit opt-in.
- Module-based: install only the features selected by the user.
- Reversible: back up files before managed changes and provide a restore path.
- Hardware-aware: detect capabilities; never assume GPU, monitor, swap, or resume configuration.
- Auditable: dry-run support, explicit package lists, readable shell code, and tests.
- Arch Linux first; no system update or driver replacement as an installer side effect.

## Status

Early development. The first implementation milestone is a safe installer foundation and a standalone, policy-aware sleep-action helper. Existing desktop integration snippets will be documented separately and will not be applied automatically.

## Planned modules

- Sleep manager and wlogout integration
- Quick Settings
- Waybar helpers and status modules
- Wallpaper tooling
- Qt / GTK appearance helpers
- Optional desktop presets (never installed by default)

## Safety boundary

DexFlux does not install or replace NVIDIA drivers, edit kernel command lines, rebuild initramfs images, create swap, change logind policy, rewrite monitor profiles, or replace the user's main Hyprland configuration.

## Development

Run the test suite with:

```bash
bash tests/run.sh
```

The installer is not yet a general-purpose dotfiles replacement tool. Review each module's documentation before installing it.

## Credits

Inspired by the HyprFlux project by [ahmad9059](https://github.com/ahmad9059/HyprFlux). Adapted components retain their upstream MIT attribution and license notices.

- HyprFlux: https://github.com/ahmad9059/HyprFlux
- HyprFlux v2.0.0: https://github.com/ahmad9059/HyprFlux/releases/tag/v2.0.0
