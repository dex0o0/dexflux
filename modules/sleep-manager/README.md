# Policy-aware sleep actions

A small, standalone helper adapted from the HyprFlux v2.0.0 sleep-action
implementation.

It checks systemd-logind before asking systemd to perform an operation:

- `suspend`: requires `CanSuspend` to report `yes` or `challenge`.
- `hibernate`: additionally requires a non-empty `resume=` kernel parameter
  and rejects `noresume`.
- `sleep`: prefers Suspend; falls back to Hibernate only when both checks pass.
- `--check`: performs the capability check without executing a power action.

## Install

~~~bash
./install.sh check sleep-manager
./install.sh install --module sleep-manager --dry-run
./install.sh install --module sleep-manager
~~~

The installed helper is:

`~/.local/share/dexflux/modules/sleep-manager/SleepAction.sh`

## Optional manual integration

No Hyprland or wlogout file is edited by the installer. Review your own
configuration before adding a keybind. For a Lua-based Hyprland config:

~~~lua
local data_home = os.getenv("XDG_DATA_HOME") or (os.getenv("HOME") .. "/.local/share")
local sleep_action = data_home .. "/dexflux/modules/sleep-manager/SleepAction.sh"
local quoted = string.format("%q", sleep_action)
hl.bind("XF86Sleep", hl.dsp.exec_cmd(quoted .. " sleep"), { locked = true })
hl.bind("SUPER + CTRL + SHIFT + H", hl.dsp.exec_cmd(quoted .. " hibernate"), {
  description = "Hibernate (requires configured resume)",
})
~~~

These are examples, not replacements for your current keybinds or power menu.

## Safety limits

The helper checks logind policy and the presence of a resume kernel parameter.
It does **not** verify that disk swap is active or large enough, initramfs/UKI
configuration is correct, or a specific laptop can resume successfully. A
successful capability check is not a hardware test.

DexFlux does not create swap, modify `/etc`, change logind policy, rebuild
initramfs, or install/replace graphics drivers. Do not copy hibernation recipes
from another machine.
