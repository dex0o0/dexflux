# Hyprland Configuration Migration Audit

Source: `dex0o0/my_hyprflux` at `8090be4360433b354a6aa4746bb311fdc4d77c8b`.
Compared with: `ahmad9059/HyprFlux` current `main` tree.

This is a report only. The migrated configuration files remain unchanged.

## Findings in the personal configuration

1. **Duplicate Qt platform-theme assignment** — `payload/UserConfigs/env-variables.lua` sets `QT_QPA_PLATFORMTHEME` first to `qt5ct`, then to `qt6ct`. The second assignment overrides the first. Current upstream removed the second assignment and explains that it can break Qt5 integration.
2. **Malformed color-picker command** — `payload/UserConfigs/user-keybinds.lua` binds `SUPER+SHIFT+P` to `hyprpicker -a / –autocopy`. The extra slash and Unicode en dash make this command malformed; upstream uses `hyprpicker -a`.
3. **Telegram launcher is not a fallback** — the `SUPER+T` command is `(64gram-desktop|telegram-desktop)`. The pipe connects stdout from the first command to the second; it does not mean “launch 64gram, otherwise Telegram”.
4. **Machine-specific touchpad identifier** — `payload/UserConfigs/laptops.lua` hardcodes `elan1010:00-04f3:3012-touchpad`. This is a maintainer-specific device name and is unlikely to match the Dell Inspiron 7559. Current upstream removed the fixed device declaration and relies on runtime touchpad discovery in its helper.
5. **Misleading binding description** — `SUPER+SHIFT+B` invokes `scripts/brightness-control`, but its description says “Sync blog”.
6. **Stale comment** — the wallpaper binding comment says two actions share `SUPER+SHIFT+W`; in this personal file the effects action is actually bound to `SUPER+CTRL+W`.
7. **Binary helper dependencies are not part of this config-only module** — the keybindings refer to `scripts/brightness-control` and `scripts/rofi-search`. Both exist in the private source repository as ELF binaries, but the current migration intentionally copies only Lua/config files. They must be packaged or provided separately before those bindings can work from a DexFlux deployment.

## Integration/compatibility notes

- `payload/UserConfigs/startup-apps.lua` starts `qs`. HyprFlux no longer includes Quickshell in its default desktop. DexFlux has a separate opt-in Quickshell module, so the startup command should be reconciled with that module's named configuration/launch helper before enabling this startup file.
- The migrated monitor and workspace files are generated or machine-specific snapshots. They should not become global defaults for other machines.
- The migration includes both Lua and legacy `.hl`/config variants to preserve the source. Only the Lua entrypoint is documented by current HyprFlux for Hyprland 0.55+.

## Upstream changes worth considering

- Persistent image/video wallpaper restoration via `StartupWallpapers.sh` and the shared Python desktop-action dispatcher.
- Policy-aware suspend/hibernate actions via `SleepAction.sh`, including logind capability checks and resume-path validation.
- Runtime touchpad discovery and guarded optional ASUS keybindings.
- Shared desktop-action modules for Rofi, wallpaper, screenshots, settings/presets, Waybar, and update checks.
- A dedicated Hyprtoolkit theme file.

No fixes are included in this audit commit.