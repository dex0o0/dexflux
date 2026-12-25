# Rofi configuration archive audit

Source: user-uploaded `rofi_conf.tar.gz`.

## Migration

- Added all 24 regular `.rasi` files, preserving their directory structure.
- Rewrote `~/.config/rofi/<file>` references to relative imports. Rofi resolves
  imports and themes relative to the file that contains the directive, which
  allows this module to be used from its DexFlux-managed path.
- Excluded `rofi/.current_wallpaper`: it was a symlink to
  `/home/dex/Pictures/wallpapers/wallhaven-7jmgey_1920x1080.png`, a personal
  absolute path, and no included theme referenced it.
- Excluded `tamrin.css`: it is a three-line generic CSS test file, not a Rofi
  Rasi theme, and no included file references it.
- Automatic Wallust palette generation is deferred for the later wallpaper
  and visualizer work; the supplied palette remains a static snapshot.

## Review fixes in the follow-up

1. `config-brightness.rasi`: removed the first duplicate theme block and
   retained the later 480px version with its wider spacing and padding.
2. `config-rofi-Beats-menu.rasi` and `config-wallpaper-effect.rasi`:
   corrected `colums` to `columns`.
3. `config-calc.rasi`: replaced the broken color declarations and old layout
   with a graphite/amber calculator theme. It keeps the `message` widget
   visible for `rofi-calc` results and includes the history list.
4. `config-wallpaper.rasi`: removed repeated declarations while preserving
   the existing values and layout.

## Findings intentionally left for later

- `0-shared-fonts.rasi` and `colors.rasi` remain reusable fragments that are
  not imported by the supplied main configuration.
- `wallust/colors-rofi.rasi` remains a static snapshot. Regeneration is
  postponed until the wallpaper/visualizer palette integration is designed.
- The calculator theme is optional and expects the separately installed
  `rofi-calc` plugin and Qalculate's `qalc` engine.

## Validation

- The module test checks the exact 24-file manifest, relative import/theme
  resolution, and the specific regressions addressed in this follow-up.
- The CI script runs Rofi's `-dump-theme` parser checks when a real Rofi
  executable is installed on the runner. When it is absent, those parser
  checks are explicitly skipped.
- A real desktop smoke test is still needed to verify calculator result
  rendering and wallpaper thumbnail appearance in the user's Rofi build.
