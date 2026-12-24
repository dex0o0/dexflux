# Waybar repository update status

A standalone, read-only Waybar custom module inspired by the update-status
handling introduced in HyprFlux v2.0.0.

## Install

~~~bash
./install.sh check waybar-updates
./install.sh install --module waybar-updates --dry-run
./install.sh install --module waybar-updates
~~~

Installed executable:

`~/.local/share/dexflux/modules/waybar-updates/waybar-updates.py`

The module uses Python's standard library. Install `pacman-contrib` separately
to provide `checkupdates`; DexFlux does not install packages automatically.

## Waybar example

Add the following custom module to your existing Waybar configuration after
reviewing your module naming and layout:

~~~json
"custom/dexflux-updates": {
  "exec": "$HOME/.local/share/dexflux/modules/waybar-updates/waybar-updates.py",
  "return-type": "json",
  "interval": 300,
  "on-click-right": "$HOME/.local/share/dexflux/modules/waybar-updates/waybar-updates.py --refresh"
}
~~~

Then add `custom/dexflux-updates` to the appropriate existing modules list.
The helper intentionally does not run `pacman -Syu` or an AUR updater.

## Behavior

- Exit code 2 from `checkupdates` means no updates; it is not treated as failure.
- Errors, timeouts, missing `checkupdates`, and an up-to-date system have distinct
  states.
- Results are cached for five minutes and shared between multiple bars using an
  advisory lock and atomic cache replacement.
- Only official repository updates are counted. AUR packages are not included.
- `--refresh` invalidates the cached result and runs a new check.

The check may briefly contend for the pacman database lock. It never starts a
package transaction.
