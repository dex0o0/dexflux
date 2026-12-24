# Personal configuration audit

This audit was refreshed against the latest `master` snapshot of the private
`dex0o0/my_hyprflux` repository:

- Previous inspected commit: `f65e1c3c60888181e0b3595a881c53116640d0f0`
- Latest inspected commit: `8090be4360433b354a6aa4746bb311fdc4d77c8b`
- The newer snapshot is one commit ahead and changes 16 paths.

The private repository is used to learn compatibility and workflow requirements.
Its complete config, profile images, backup folders, generated wallpaper data,
and user-specific assets are not copied into this public repo. The active
script files are ported separately into the opt-in `personal-scripts` module;
this does not copy the configuration or rewrite the live setup.

## Stable compatibility facts

- The active Hyprland entrypoint uses the Lua API (Hyprland 0.55+).
- The current defaults in the inspected snapshot are Foot, Thunar, and Neovim.
- Quickshell is part of the user's workflow, including an overview and an audio
  spectrum IPC action.
- Startup also references Waybar, SwayNC, Hypridle, NetworkManager's applet,
  clipboard history, and Awww wallpaper tooling.
- Monitor/workspace files are generated and managed separately with
  nwg-displays. The newest snapshot records eDP-1 and HDMI-A-1 at 1920×1080,
  positioned side by side. DexFlux must never overwrite these generated files.
- Personal keybinds launch user scripts and applications, so new bindings must
  remain manual and be checked for conflicts.
- The laptop module contains guarded ASUS-specific device and utility references.
  Those must not be treated as generic laptop defaults.
- The repository contains historical backups and prebuilt executables. They are
  not used as DexFlux source payloads.

## Changes in the newest personal snapshot

The latest commit adds or updates:

- A Rofi reminder menu at `scripts/remind-rofi.sh`, which expects a separate
  executable at `~/.local/bin/remind`, plus Rofi, jq, notify-send, and an
  optional `remind.rasi` theme.
- New `scripts/brightness-control` and `scripts/rofi-search` files. Both are
  ELF binaries (about 530 KB and 824 KB), not source scripts.
- A Wallust template and an Awww wallpaper helper update that synchronizes the
  current wallpaper into local caches before generating colors. The helper
  assumes the Awww cache layout `~/.cache/awww/0.12.1/`; a general module must
  detect the installed version/layout instead of assuming that path.
- Updated music selection and blur toggling helpers.
- Updated personal keybinds and monitor profile timestamps.
- The current active script inventory across `scripts/` and `UserScripts/`,
  plus `hyprlock/Scripts/songdetail.sh` and `initial-boot.sh`.

The ELF files correspond to tools in the separate public
[`dex0o0/hyprtools`](https://github.com/dex0o0/hyprtools) Rust workspace.
The source repository includes `rofi-search`, `brightness-control`,
`remind`, and `remind-daemon`, under MIT. DexFlux therefore builds them from
a pinned source commit instead of copying opaque binaries. The build output
goes to `~/.local/bin`; existing binaries are left untouched unless
`--force` is explicitly selected, in which case backups are created.

## Personal script migration

The `personal-scripts` module ports **76 active script files** from source
commit `8090be4360433b354a6aa4746bb311fdc4d77c8b`. It preserves the
`scripts/`, `UserScripts/`, and Hyprlock helper layout under
`~/.local/share/dexflux/modules/personal-scripts/`.

The migration deliberately excludes:

- `.bak` and other backup copies;
- the prebuilt `brightness-control` and `rofi-search` ELF binaries, which
  are built from source by the separate `hyprtools` module;
- Hyprland configuration, user keybinds, startup configuration, themes, fonts,
  profile images, and generated wallpaper content.

The following are present but non-executable (mode `0644`) under
`manual-only/`: the one-time `initial-boot.sh`, OS package updater,
HyprFlux/KooLs updater scripts, NixOS-specific helpers, a mount helper with a
device-path assumption, the Swww/Wallust legacy helper, and the older reminder
UI already superseded by DexFlux's `remind-rofi` module.

Two obsolete absolute paths pointing at `/home/ahmad` were generalized:
`SyncBlog.sh` now supports `DEXFLUX_BLOG_SOURCE`,
`DEXFLUX_BLOG_DESTINATION`, and `DEXFLUX_BLOG_REPO`; `notes-ai` supports
`NOTES_ROOT` and otherwise defaults below `$HOME/Documents`.

Licensing is retained per source: HyprFlux-derived content remains MIT,
JaKooLit-derived helpers remain GPL-3.0 (license included in the module), and
the ArchWiki wallpaper rotation example is attributed under CC BY-SA 4.0.
The module does not install dependencies or change any existing keybind,
startup entry, or live script path.

## Manual keybind review flags

The newest `UserConfigs/user-keybinds.lua` appears to contain two collisions
that should be reviewed before new bindings are copied:

1. `SUPER + R` is bound to Foliate earlier in the file and to the Remind menu
   near the end.
2. `SUPER + SHIFT + B` now launches the binary `brightness-control`, while
   its description still says `Sync blog`. The older binding to
   `UserScripts/SyncBlog.sh` is no longer present in the inspected version.

These are observations from the repository, not changes made by DexFlux. No
personal keybinds have been modified.

## DexFlux integration policy

DexFlux installs only into its own
`~/.local/share/dexflux/modules/<module>/` namespace. It must not edit:

- `hyprland.lua` or its required Lua modules;
- startup apps, existing keybinds, window rules, or environment variables;
- generated monitor and workspace profiles;
- Waybar, Quickshell, Rofi, SwayNC, wlogout, or lock-screen configuration;
- the original user script paths, images, themes, or fonts.

The `personal-scripts` module is an independent, optional copy under the
DexFlux module directory. It does not move, delete, or replace files under
`~/.config/hypr/scripts` or the original `UserScripts` path, and it does not
add any keybinds.

The Rofi reminder workflow also exists as a maintained opt-in DexFlux module.
Its command-line backend can be built with the optional HyprTools module.
Themes are copied only when their destination does not already exist, and the
Remind service remains disabled unless explicitly enabled.

## Wallpaper sync portability

The personal `WallpaperAwww.sh` helper previously assumed the
`~/.cache/awww/0.12.1/` directory. DexFlux's `wallpaper-sync` module instead
searches the versioned cache directories for the selected monitor, chooses the
newest matching cache entry, and writes a stable symlink only under
`~/.local/state/dexflux/wallpaper/`. Wallust regeneration is explicit, and
existing Hyprland/Rofi settings remain untouched.
