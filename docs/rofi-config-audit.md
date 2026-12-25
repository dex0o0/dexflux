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
- No Rasi styling or menu behavior was intentionally changed.

## Findings retained for later cleanup

1. `config-brightness.rasi` contains two near-complete copies of the same
   theme. The later block changes the window width from 440px to 480px and
   changes some spacing/padding values. Both copies are retained as supplied.
2. `config-rofi-Beats-menu.rasi` and `config-wallpaper-effect.rasi` use
   `colums` instead of `columns` in their `listview` blocks. This is likely
   an ineffective/unknown property; the existing behavior is preserved.
3. `config-calc.rasi` spells `background-color` as `backgrund-color` in
   two places. The intended background styling may therefore not take effect.
4. `config-wallpaper.rasi` repeats the same `horizontal-align` declaration
   and repeats `padding` in its `element` block.
5. `0-shared-fonts.rasi` and `colors.rasi` are included as reusable fragments
   but are not imported by the supplied main configuration.
6. The Wallust palette is a dated static snapshot. It can become visually
   inconsistent with later wallpapers until regenerated or replaced.

## Validation

- The module test checks the exact 24-file manifest, relative import/theme
  resolution, and absence of the original absolute import prefix.
- The execution environment used for this migration does not have the `rofi`
  executable, so no real Rofi parser/runtime check was possible here.
- GitHub Actions can run the optional Rofi parse step only when Rofi is present
  on the runner; otherwise it reports that parser validation was skipped.
