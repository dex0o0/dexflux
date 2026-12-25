# Personal Hyprland Configuration

This module preserves the Lua and configuration files from the private
`dex0o0/my_hyprflux` repository at source commit
`8090be4360433b354a6aa4746bb311fdc4d77c8b`.

It is a source-preserving migration: files are copied without bug fixes,
behavior changes, path rewrites, or automatic activation. Both current Lua
files and legacy Hyprlang/config variants are retained so they can be audited
and compared independently.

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
