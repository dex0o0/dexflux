# HyprTools source builder

Builds the user's separate [HyprTools](https://github.com/dex0o0/hyprtools)
Rust workspace from source at a pinned commit. This replaces no opaque ELF
binaries from `my_hyprflux`; it rebuilds the corresponding tools from their
auditable source.

Pinned source:

- Repository: `https://github.com/dex0o0/hyprtools`
- Commit: `a3d7ce1d2119b6e0cb4d4ebe4d26e04e370ed939`
- License: MIT (see the upstream repository).

## Requirements

- Git
- Rust and Cargo
- Runtime tools depend on which binary you use: Rofi, `brightnessctl`,
  `jq`, `notify-send`, and systemd user services for the Remind daemon.

## Install the DexFlux wrapper

~~~bash
bash ./install.sh check hyprtools
bash ./install.sh install --module hyprtools --dry-run
bash ./install.sh install --module hyprtools
~~~

## Build or install HyprTools

~~~bash
~/.local/share/dexflux/modules/hyprtools/hyprtools.sh --check
~/.local/share/dexflux/modules/hyprtools/hyprtools.sh build --dry-run
~/.local/share/dexflux/modules/hyprtools/hyprtools.sh install --dry-run
~/.local/share/dexflux/modules/hyprtools/hyprtools.sh install
~~~

The wrapper clones the pinned source into the DexFlux cache, verifies its
origin and commit, and builds the workspace into a separate cache directory.
It installs `rofi-search`, `brightness-control`, `remind`, and
`remind-daemon` into `~/.local/bin`.

Existing binaries are left untouched by default. Use `--force` to replace
regular files; replaced files are backed up under
`~/.local/state/dexflux/hyprtools-backups/`. Symlinks are never followed or
replaced.

Rofi themes are copied into `~/.config/rofi` only when the destination file
does not already exist. Existing themes are preserved. The module does not
edit `hyprland.lua`, personal keybinds, or files under
`~/.config/hypr/scripts`.

## Remind daemon

The Remind CLI can add, list, and remove reminders. The daemon sends
notifications for due reminders. Installing binaries does not start or enable
the service.

To explicitly enable the per-user service after installing the binaries:

~~~bash
~/.local/share/dexflux/modules/hyprtools/hyprtools.sh service-enable
~~~

The service file is installed only if no `remind.service` already exists.
Enabling the service is an explicit action and requires a working
`systemctl --user` session.

## Offline or local source

Set `DEXFLUX_HYPRTOOLS_SOURCE` to an existing Git checkout at the exact pinned
commit to avoid cloning:

~~~bash
DEXFLUX_HYPRTOOLS_SOURCE="$HOME/src/hyprtools" \
  ~/.local/share/dexflux/modules/hyprtools/hyprtools.sh install
~~~

A different source revision is rejected so builds remain reproducible.
