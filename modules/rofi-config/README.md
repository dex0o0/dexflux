# Personal Rofi configuration

This opt-in module packages the supplied Rofi themes and configuration
fragments as an independently usable Rofi configuration directory.

It contains 24 `.rasi` files, including the main theme, specialized menus,
the Wallust color snapshot, and the reminder theme. The original theme
settings are preserved. The only source-path adjustment is that references
to `~/.config/rofi/` are changed to relative imports so Rofi can resolve
the included files while they live in the DexFlux module directory.

## Install

```bash
./install.sh check rofi-config
./install.sh install --module rofi-config --dry-run
./install.sh install --module rofi-config
```

The module is installed without replacing `~/.config/rofi`:

```text
${XDG_DATA_HOME:-~/.local/share}/dexflux/modules/rofi-config/
```

## Run themes

Set the path once in a shell:

```bash
ROFI_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/dexflux/modules/rofi-config"
```

Main launcher:

```bash
rofi -config "$ROFI_DIR/config.rasi" -show drun
```

Specialized menus can be selected explicitly:

```bash
rofi -show drun -theme "$ROFI_DIR/config-Animations.rasi"
rofi -show drun -theme "$ROFI_DIR/config-Monitors.rasi"
rofi -dmenu -theme "$ROFI_DIR/config-brightness.rasi"
rofi -dmenu -theme "$ROFI_DIR/config-search.rasi"
```

The reminder theme can be used with the existing `remind-rofi` module:

```bash
DEXFLUX_REMIND_THEME="$ROFI_DIR/remind.rasi" \
  "$HOME/.local/share/dexflux/modules/remind-rofi/remind-rofi.sh"
```

Use a full module path when launching a theme from a script or keybinding.
This module does not add or change any Hyprland keybindings.

## Dependencies and appearance

- Required: `rofi`.
- Recommended font: JetBrainsMono Nerd Font (the themes refer to this family).
- Optional: Wallust, only if you want to regenerate the included color palette.

`wallust/colors-rofi.rasi` is the palette snapshot supplied in the archive.
It is not regenerated automatically and does not require Wallust at runtime.

## Safety

- Installing this module only copies files into the DexFlux module directory.
- It does not alter `~/.config/rofi`, change the default Rofi theme, or edit
  Hyprland configuration.
- It does not install fonts, Rofi, or Wallust.
- The supplied `.current_wallpaper` symlink was excluded because it pointed
  to a personal absolute path and is not referenced by the included themes.
- The unrelated `tamrin.css` file was excluded; it is not a Rofi Rasi theme.

See `docs/rofi-config-audit.md` for the review findings and validation limits.
