# Personal configuration audit

The private `my_hyprflux` repository was inspected as a source of compatibility
and workflow context. Its user configuration is not copied wholesale into this
public repository.

## Relevant observations

- The active entrypoint uses Hyprland's Lua configuration API and imports
  separate modules for settings, environment, decorations, animations,
  keybinds, laptop behavior, window rules, startup, monitors, and workspaces.
- The app defaults in the inspected snapshot are Foot, Thunar, and Neovim.
- Quickshell is part of the desktop workflow. The startup module also references
  Waybar, SwayNC, Hypridle, NetworkManager's applet, clipboard history, and
  wallpaper tooling.
- Monitor profiles are generated/managed separately with nwg-displays. DexFlux
  must not replace generated monitor/workspace files.
- Personal keybinds launch user scripts and applications. New shortcuts must be
  opt-in and checked for conflicts rather than copied into the live config.
- The laptop config contains guarded ASUS-specific device and utility references;
  those must not be treated as generic laptop defaults.
- The repository contains backups, profile images, generated wallpaper data, and
  third-party assets. These are not installer payloads.

## Compatibility policy

DexFlux modules must not rewrite the existing Hyprland Lua entrypoint, startup
apps, keybinds, monitor/workspace files, Waybar layout, or lock-screen assets.
The installer writes only into its own `~/.local/share/dexflux/modules/`
namespace and records reversible backups there when updating a module.

The personal repo is used to discover integration points and preserve current
behavior, not to publish private assets or machine-specific settings.
