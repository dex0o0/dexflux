# Rofi reminder menu

A standalone, opt-in port of the reminder workflow from the updated personal
`my_hyprflux` configuration. It is not part of the HyprFlux distribution
installer.

## Requirements

- `rofi`
- `jq`
- `notify-send` (provided by libnotify)
- The separate reminder CLI at `~/.local/bin/remind`

DexFlux does not download or install the reminder CLI itself. It may be supplied
through `DEXFLUX_REMIND_BIN` when invoking the script.

The optional Rofi theme is read from
`$XDG_CONFIG_HOME/rofi/remind.rasi` or `~/.config/rofi/remind.rasi`. If it is
not present, the module falls back to Rofi's active default theme. No theme or
Rofi config is overwritten.

## Install

~~~bash
bash ./install.sh check remind-rofi
bash ./install.sh install --module remind-rofi --dry-run
bash ./install.sh install --module remind-rofi
~~~

Run the installed menu:

~~~bash
~/.local/share/dexflux/modules/remind-rofi/remind-rofi.sh
~~~

Check runtime dependencies without opening the menu:

~~~bash
~/.local/share/dexflux/modules/remind-rofi/remind-rofi.sh --check
~~~

## Optional Hyprland Lua binding

Review your current keybinds before adding a new shortcut. This module does not
change `hyprland.lua` or `UserConfigs/user-keybinds.lua`.

~~~lua
local remind = os.getenv("HOME") ..
  "/.local/share/dexflux/modules/remind-rofi/remind-rofi.sh"
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(remind), {
    description = "Open reminder menu",
})
~~~

Use a shortcut that is free in your own configuration; the example above is
illustrative only.

## Safety and behavior

- Reminder text and duration/date inputs are passed as separate argv elements,
  not interpolated into a shell command.
- Removing a reminder requires an explicit Yes selection.
- The helper never edits Rofi, Hyprland, or startup configuration.
- If the configured reminder CLI or dependencies are missing, the module exits
  with a diagnostic instead of attempting installation.
