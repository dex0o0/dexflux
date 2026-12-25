# Personal Rofi configuration

This opt-in module packages the supplied Rofi themes and configuration
fragments as an independently usable Rofi configuration directory.

It contains 24 `.rasi` files, including the main theme, specialized menus,
the calculator theme, the Wallust color snapshot, and the reminder theme.
Legacy `~/.config/rofi/...` imports are relative so themes resolve from the
DexFlux-managed module directory.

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

Calculator:

```bash
rofi -show calc -modi calc -no-show-match -no-sort \
  -theme "$ROFI_DIR/config-calc.rasi"
```

The calculator theme is designed for the optional `rofi-calc` plugin, which
uses Qalculate's `qalc` engine. Install both separately if you want calculator
mode; they are not required by the Rofi configuration module itself.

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
- Optional calculator: `rofi-calc` and Qalculate (`qalc`).
- Optional: Wallust, only if you want to regenerate the included color palette.

`wallust/colors-rofi.rasi` is the palette snapshot supplied in the archive.
It is not regenerated automatically and does not require Wallust at runtime.
Automatic palette generation is intentionally deferred to the later visualizer
and wallpaper integration work.

## Safety

- Installing this module only copies files into the DexFlux module directory.
- It does not alter `~/.config/rofi`, change the default Rofi theme, or edit
  Hyprland configuration.
- It does not install fonts, Rofi, Wallust, `rofi-calc`, or Qalculate.
- The supplied `.current_wallpaper` symlink was excluded because it pointed
  to a personal absolute path and is not referenced by the included themes.
- The unrelated `tamrin.css` file was excluded; it is not a Rofi Rasi theme.

See `docs/rofi-config-audit.md` for the review findings and validation limits.
