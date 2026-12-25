#!/usr/bin/env python3
"""Read-only Arch repository update status for a Waybar custom module."""

from __future__ import annotations

import argparse
import fcntl
import json
import os
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

CACHE_TTL_SECONDS = 300
CHECK_TIMEOUT_SECONDS = 90


def payload(text: str, tooltip: str, state: str) -> dict[str, str]:
    return {"text": text, "tooltip": tooltip, "alt": state, "class": state}


def classify_result(returncode: int, stdout: str, stderr: str) -> dict[str, str]:
    packages = [line.strip() for line in stdout.splitlines() if line.strip()]
    hint = "\nLeft click: open your updater · Right click: refresh status"
    if returncode == 2:
        return payload(
            "✓", "Official repository packages are up to date." + hint, "updated"
        )
    if returncode != 0:
        detail = stderr.strip() or f"checkupdates exited with status {returncode}"
        return payload("!", "Update check failed: " + detail[:400] + hint, "error")
    if not packages:
        return payload(
            "✓", "Official repository packages are up to date." + hint, "updated"
        )

    listing = "\n".join(packages[:20])
    if len(packages) > 20:
        listing += f"\n… and {len(packages) - 20} more"
    return payload(f"↓ {len(packages)}", listing + hint, "updates")


def query_status() -> dict[str, str]:
    executable = shutil.which("checkupdates")
    if executable is None:
        return payload(
            "?", "Install pacman-contrib to enable checkupdates.", "unavailable"
        )

    try:
        result = subprocess.run(
            [executable],
            capture_output=True,
            text=True,
            timeout=CHECK_TIMEOUT_SECONDS,
            check=False,
        )
    except subprocess.TimeoutExpired:
        return payload("!", "Update check timed out; right click to retry.", "error")
    except OSError as error:
        return payload("!", f"Could not run checkupdates: {error}", "error")

    return classify_result(result.returncode, result.stdout, result.stderr)


def cache_directory() -> Path:
    override = os.environ.get("DEXFLUX_CACHE_DIR")
    if override:
        custom = Path(override).expanduser()
        if custom.is_absolute():
            return custom
    override = os.environ.get("XDG_CACHE_HOME")
    base = Path(override).expanduser() if override else Path.home() / ".cache"
    if not base.is_absolute():
        base = Path.home() / ".cache"
    return base / "dexflux"


def read_cache(path: Path) -> dict[str, str] | None:
    try:
        document = json.loads(path.read_text(encoding="utf-8"))
        age = time.time() - float(document["time"])
        value = document["payload"]
        if 0 <= age < CACHE_TTL_SECONDS and isinstance(value, dict):
            return value
    except (OSError, ValueError, TypeError, KeyError):
        pass
    return None


def write_cache(path: Path, value: dict[str, str]) -> None:
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    temporary_name = ""
    try:
        with tempfile.NamedTemporaryFile(
            mode="w",
            encoding="utf-8",
            dir=path.parent,
            prefix=".waybar-updates-",
            delete=False,
        ) as temporary:
            temporary_name = temporary.name
            json.dump({"time": time.time(), "payload": value}, temporary)
            temporary.write("\n")
        os.chmod(temporary_name, 0o600)
        os.replace(temporary_name, path)
    finally:
        if temporary_name:
            try:
                os.unlink(temporary_name)
            except FileNotFoundError:
                pass


def get_status(refresh: bool = False) -> dict[str, str]:
    directory = cache_directory()
    directory.mkdir(mode=0o700, parents=True, exist_ok=True)
    cache_file = directory / "waybar-updates.json"
    lock_file = directory / "waybar-updates.lock"

    with lock_file.open("a", encoding="utf-8") as lock:
        fcntl.flock(lock.fileno(), fcntl.LOCK_EX)
        if refresh:
            cache_file.unlink(missing_ok=True)
        else:
            cached = read_cache(cache_file)
            if cached is not None:
                return cached

        value = query_status()
        write_cache(cache_file, value)
        return value


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--refresh",
        action="store_true",
        help="bypass the five-minute cache and run a fresh read-only check",
    )
    args = parser.parse_args()
    print(json.dumps(get_status(refresh=args.refresh), ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
