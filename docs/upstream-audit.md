# HyprFlux v2.0.0 audit

Sources:

- Upstream: https://github.com/ahmad9059/HyprFlux
- Release: https://github.com/ahmad9059/HyprFlux/releases/tag/v2.0.0
- License: MIT. See `LICENSE` and `NOTICE.md`.

The v1.5.0 → v2.0.0 source comparison shows broad changes across the installer,
hardware detection, Hyprland Lua configuration, desktop scripts, Waybar, SwayNC,
wlogout, Rofi, and Qt theming. It is not a simple visual refresh.

Notable v2.0.0 additions/refactors include:

- `SleepAction.sh`: checks logind capabilities before starting sleep actions.
- `DesktopActions.py` and `hyprflux/`: shared Python entrypoint and helpers for
  desktop actions, settings, wallpaper, media, Rofi, and Waybar.
- Quick Settings: menu for editing user config and launching desktop tools.
- Waybar status helpers: update counts, application launching, metadata, and
  per-instance Cava management.
- `hyprtoolkit.conf`, Qt/Kvantum theming, redesigned wlogout, and improved
  sleep/hibernate filtering.
- Extensive installer, ISO, and hardware-detection work intended for fresh Arch
  installations.

## DexFlux porting policy

DexFlux is an add-on layer for an already working system, not an OS installer.
The current implementation deliberately excludes the ISO, base installer,
package transactions, boot/login theming, wholesale dotfile deployment, and
automatic hardware configuration.

Implemented opt-in modules:

1. **sleep-manager** — a policy-aware helper installed under
   `~/.local/share/dexflux/`. No keybind, wlogout layout, logind policy, swap,
   initramfs, or kernel command line is changed.
2. **waybar-updates** — a read-only update status helper with explicit errors and
   a five-minute shared cache. It never upgrades packages.
3. **remind-rofi** — a Rofi front-end for the separately managed Remind CLI. It
   does not modify the user's Rofi theme or add a keybinding.
4. **hyprtools** — a source builder for the separate HyprTools Rust workspace,
   pinned to a reviewed commit. Existing binaries are not overwritten without
   an explicit `--force`, and the reminder service is opt-in.

Quick Settings and other Python helpers remain future work until their
HyprFlux-specific paths, packages, Rofi themes, app defaults, and config
assumptions are removed or made optional.

## Hardware-specific material excluded

HyprFlux's hibernation notes describe a different ASUS laptop and a specific
AMD/NVIDIA driver, Wi-Fi, swap, initramfs, and firmware setup. Those instructions
are not portable and must not be copied as defaults. Failed S3/ACPI experiments
and machine-specific disk UUIDs are excluded.

The sleep helper checks policy and a resume kernel parameter only. Actual
hibernation still requires a machine-specific swap/initramfs/driver setup and
a successful power-off/resume test.
