# Hyprland Configuration Migration Audit

Source: `dex0o0/my_hyprflux` at `8090be4360433b354a6aa4746bb311fdc4d77c8b`.
Compared with: `ahmad9059/HyprFlux` current `main` tree.

This report tracks the source-preserving migration and the follow-up requested
changes in this PR. Fixes are limited to the listed findings; no unrelated
configuration behavior has been changed.

## Findings and dispositions

1. **Duplicate Qt platform-theme assignment — fixed.** The second
   `QT_QPA_PLATFORMTHEME=qt6ct` assignment was removed. The retained `qt5ct`
   value is the upstream-compatible setting; Qt6ct also provides the Qt5
   plugin key, so assigning the variable twice can break Qt5 theme integration.
2. **Malformed color-picker command — explained, intentionally unchanged.**
   The existing binding uses `hyprpicker -a / –autocopy`. The `-a` option
   already means autocopy. The slash and Unicode en dash are not valid flags;
   in the current upstream argument parser they are treated as non-option
   arguments, so the picker should still start and autocopy because of `-a`.
   They are redundant/misleading rather than a reliable failure trigger.
3. **Telegram shortcut — removed.** The `SUPER+T` binding attempted to run
   `(64gram-desktop|telegram-desktop)`, which is shell pipeline syntax, not
   “try the first application, otherwise the second”. The shortcut was removed
   because Telegram is launched from the Rofi application launcher.
4. **Machine-specific touchpad identifier — fixed.** The static ROG device
   name and `hl.device` declaration were removed from `laptops.lua`.
   `TouchPad.sh` now queries the live Hyprland device list and toggles every
   matching touchpad. An exact `HYPRFLUX_TOUCHPAD` override is available if
   a device's reported name does not contain “touchpad”.
5. **Misleading binding description — fixed.** `SUPER+SHIFT+B` still runs
   `scripts/brightness-control`, but its description now says
   “Brightness Control”.
6. **Stale wallpaper comment — fixed.** The comment now states that wallpaper
   selection and wallpaper effects use separate shortcuts; the actual
   `SUPER+SHIFT+W` and `SUPER+CTRL+W` bindings are unchanged.
7. **Binary helper dependencies — packaged.** The prebuilt
   `scripts/brightness-control` and `scripts/rofi-search` ELF files are now
   included in the optional `personal-scripts` module manifest. They are
   copied byte-for-byte; DexFlux does not rebuild them.

## Sleep and Hibernate integration

The existing optional `sleep-manager` module is used rather than creating a
duplicate helper. The migrated `XF86Sleep` key uses its `sleep` action when
the module is installed: it tries Suspend first, then Hibernate only when
logind permits it and a resume kernel parameter is configured. A dedicated
`SUPER+CTRL+SHIFT+H` binding requests Hibernate explicitly. When the module
is absent, the original XF86Sleep-to-Suspend behavior is retained.

These checks do not verify that swap is active or large enough, that initramfs
resume configuration is correct, or that the machine can successfully resume.
A capability check is not a hardware test.

## Integration and compatibility notes

- `startup-apps.lua` still starts `qs`. Quickshell is an opt-in DexFlux
  module, so this startup entry should only be enabled when that module and
  its configuration are installed.
- Monitor and workspace files are generated or machine-specific snapshots;
  they should not become global defaults for other machines.
- The migration keeps Lua and legacy `.hl`/config variants for reference.
  The active Lua entrypoint targets Hyprland 0.55+.

## Deferred upstream features

- Wallpaper restoration was not ported: the current user's workflow already
  restores wallpapers reliably.
- The shared Desktop Actions dispatcher is deferred to DexFlux v2/v3.
- The Hyprtoolkit theme is recorded for v2/v3 review.
