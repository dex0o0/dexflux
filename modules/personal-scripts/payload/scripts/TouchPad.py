#!/usr/bin/env python3
"""Toggle all touchpads discovered from the active Hyprland session."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from typing import Any


def find_touchpads(payload: dict[str, Any], override: str | None = None) -> list[str]:
    """Return the names of active Hyprland mouse devices identified as touchpads."""
    mice = payload.get("mice", [])
    if not isinstance(mice, list):
        raise ValueError("hyprctl returned an invalid mice list")

    names: set[str] = set()
    for device in mice:
        if not isinstance(device, dict):
            continue
        name = device.get("name")
        if not isinstance(name, str) or not name:
            continue
        if override:
            if name == override:
                names.add(name)
        elif "touchpad" in name.casefold():
            names.add(name)

    if not names:
        if override:
            raise RuntimeError(
                f"Touchpad '{override}' was not found in hyprctl devices; "
                "check the exact name or unset HYPRFLUX_TOUCHPAD."
            )
        raise RuntimeError(
            "No touchpad was detected in hyprctl devices. "
            "Set HYPRFLUX_TOUCHPAD to an exact device name when automatic "
            "matching is insufficient."
        )
    return sorted(names)


def lua_string(value: str) -> str:
    """Encode every UTF-8 byte as a fixed-width Lua decimal escape."""
    return '"' + "".join(f"\\{byte:03d}" for byte in value.encode("utf-8")) + '"'


def build_toggle_code(names: list[str]) -> str:
    if not names:
        raise ValueError("at least one touchpad name is required")
    encoded_names = ",".join(lua_string(name) for name in names)
    return (
        f"local names = {{{encoded_names}}}; "
        "_G.dexflux_touchpads = _G.dexflux_touchpads or {}; "
        "for _, name in ipairs(names) do "
        "local was_enabled = _G.dexflux_touchpads[name]; "
        "if was_enabled == nil then was_enabled = true end; "
        "local enabled = not was_enabled; "
        "hl.device({ name = name, enabled = enabled }); "
        "_G.dexflux_touchpads[name] = enabled; "
        "end"
    )


def run_command(args: list[str]) -> subprocess.CompletedProcess[str]:
    try:
        return subprocess.run(
            args,
            check=True,
            capture_output=True,
            text=True,
            timeout=10,
        )
    except subprocess.CalledProcessError as error:
        detail = error.stderr.strip() or error.stdout.strip() or "command failed"
        raise RuntimeError(detail) from error
    except subprocess.TimeoutExpired as error:
        raise RuntimeError(f"{args[0]} timed out") from error


def main() -> int:
    override = os.environ.get("HYPRFLUX_TOUCHPAD")
    try:
        devices_result = run_command(["hyprctl", "-j", "devices"])
        devices = json.loads(devices_result.stdout)
        names = find_touchpads(devices, override)
        run_result = run_command(["hyprctl", "eval", build_toggle_code(names)])
        if run_result.stdout.strip() != "ok":
            raise RuntimeError(run_result.stdout.strip() or "Hyprland rejected the toggle")

        if shutil.which("notify-send"):
            subprocess.run(
                ["notify-send", "-u", "low", "Touchpad", "Touchpad state toggled"],
                check=False,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=3,
            )
        return 0
    except (OSError, RuntimeError, ValueError, json.JSONDecodeError) as error:
        print(f"TouchPad: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
