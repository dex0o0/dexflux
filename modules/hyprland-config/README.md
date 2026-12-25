# Personal Hyprland Configuration

This module preserves the Lua and configuration files from the private
`dex0o0/my_hyprflux` repository at source commit
`8090be4360433b354a6aa4746bb311fdc4d77c8b`.

It is primarily a source-preserving migration: both current Lua files and
legacy Hyprlang/config variants are retained so they can be audited and
compared independently. Two small Quickshell integration adjustments are
included in the Lua files:

- Startup launches the named DexFlux Quickshell configuration when its helper
  and configuration link are present; otherwise it preserves the user's
  existing default `qs` startup behavior.
- `SUPER + A` and `SUPER + SHIFT + V` are registered only when the DexFlux
  configuration link exists, and call the Quickshell helper's scoped IPC
  command so they cannot toggle a different default configuration.

These changes do not replace the user's active Hyprland configuration or
install the Quickshell module automatically.

## Safety

- The module is opt-in and does not replace `~/.config/hypr`.
- It does not change the active Hyprland entrypoint, keybindings, startup,
  monitor configuration, themes, services, or system packages.
- Generated/stateful files are included as source snapshots only; do not
  treat them as authoritative generated output.
- Review paths and dependencies before linking any file into a live config.

## Layout

The original directory layout is preserved under `payload/`: `UserConfigs/`,
`configs/`, `animations/`, `Monitor_Profiles/`, and the top-level
Hyprland/Hyprlock/Hypridle/monitor/workspace configuration files.

Backups and the dated `before-hyprflux-*` snapshot directory are excluded.
Personal scripts are maintained separately in the `personal-scripts` module.

## Source audit

No runtime or syntax repair is performed during migration. Known issues and
compatibility concerns are documented separately after the transfer audit.
