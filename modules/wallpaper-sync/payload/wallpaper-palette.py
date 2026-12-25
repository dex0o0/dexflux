#!/usr/bin/env python3
"""Generate isolated Wallust palettes for each active Awww monitor."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent
PROVIDER = ROOT / "wallpaper-provider.sh"
MONITOR_RE = re.compile(r"^[A-Za-z0-9_.-]+$")
HEX_RE = re.compile(r"^#[0-9a-fA-F]{6}$")
TEMPLATE = """{
  "accentPrimary": "{{color4}}",
  "spectrumSecondary": "{{color5}}"
}
"""


def log(message: str) -> None:
    print(f"dexflux-wallpaper-palette: {message}", file=sys.stderr)


def cache_directory() -> Path:
    cache_home = Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache")))
    if not cache_home.is_absolute():
        cache_home = Path.home() / ".cache"
    return cache_home / "dexflux" / "wallpaper-palettes"


def ensure_safe_directory(path: Path) -> None:
    current = Path(path.anchor)
    for part in path.parts[1:]:
        current = current / part
        if current.is_symlink():
            raise RuntimeError(f"refusing symlinked cache path: {current}")
        if current.exists() and not current.is_dir():
            raise RuntimeError(f"cache path component is not a directory: {current}")
        current.mkdir(mode=0o700, exist_ok=True)


def palette_path(cache: Path, monitor: str) -> Path:
    if not MONITOR_RE.fullmatch(monitor) or monitor in {".", ".."}:
        raise RuntimeError(f"unsafe monitor name: {monitor!r}")
    return cache / f"{monitor}.json"


def remove_generated(path: Path) -> None:
    if path.is_symlink():
        raise RuntimeError(f"refusing symlinked palette path: {path}")
    if path.exists():
        if not path.is_file():
            raise RuntimeError(f"palette path is not a regular file: {path}")
        path.unlink()


def read_cached(path: Path, monitor: str, wallpaper: str, stat: os.stat_result) -> bool:
    if path.is_symlink() or not path.is_file():
        return False
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return False
    return bool(
        isinstance(data, dict)
        and data.get("schema_version") == 1
        and data.get("monitor") == monitor
        and data.get("wallpaper") == wallpaper
        and data.get("mtime_ns") == stat.st_mtime_ns
        and data.get("size") == stat.st_size
        and isinstance(data.get("accentPrimary"), str)
        and HEX_RE.fullmatch(data["accentPrimary"])
        and isinstance(data.get("spectrumSecondary"), str)
        and HEX_RE.fullmatch(data["spectrumSecondary"])
    )


def extract_palette(wallust: str, wallpaper: str, monitor: str, image_stat: os.stat_result, target: Path) -> None:
    with tempfile.TemporaryDirectory(prefix=".wallust-", dir=target.parent) as temporary:
        temp = Path(temporary)
        templates = temp / "templates"
        templates.mkdir(mode=0o700)
        (templates / "palette.json").write_text(TEMPLATE, encoding="utf-8")
        rendered = temp / "rendered.json"
        config = temp / "wallust.toml"
        config.write_text(
            "[templates]\n"
            f"dexflux = {{ template = \"palette.json\", target = {json.dumps(str(rendered))} }}\n",
            encoding="utf-8",
        )
        result = subprocess.run(
            [
                wallust,
                "--config-file", str(config),
                "--templates-dir", str(templates),
                "--no-hooks",
                "run", wallpaper,
                "--skip-sequences",
                "--quiet",
            ],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            text=True,
        )
        if result.returncode != 0:
            detail = result.stderr.strip().splitlines()
            raise RuntimeError(detail[-1] if detail else f"wallust exited with {result.returncode}")
        try:
            colors = json.loads(rendered.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as error:
            raise RuntimeError(f"wallust did not produce valid palette JSON: {error}") from error

    primary = colors.get("accentPrimary") if isinstance(colors, dict) else None
    secondary = colors.get("spectrumSecondary") if isinstance(colors, dict) else None
    if not isinstance(primary, str) or not HEX_RE.fullmatch(primary):
        raise RuntimeError("wallust returned an invalid primary color")
    if not isinstance(secondary, str) or not HEX_RE.fullmatch(secondary):
        raise RuntimeError("wallust returned an invalid secondary color")

    payload: dict[str, Any] = {
        "schema_version": 1,
        "monitor": monitor,
        "wallpaper": wallpaper,
        "mtime_ns": image_stat.st_mtime_ns,
        "size": image_stat.st_size,
        "accentPrimary": primary,
        "spectrumSecondary": secondary,
    }
    temporary_file = target.with_name(f".{target.name}.{os.getpid()}.tmp")
    try:
        temporary_file.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
        os.chmod(temporary_file, 0o600)
        os.replace(temporary_file, target)
    finally:
        try:
            temporary_file.unlink()
        except FileNotFoundError:
            pass


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--refresh", action="store_true", help="refresh palettes for all active monitors")
    parser.parse_args()

    if not PROVIDER.is_file() or PROVIDER.is_symlink():
        log(f"wallpaper provider is unavailable: {PROVIDER}")
        return 1

    try:
        result = subprocess.run(
            ["bash", str(PROVIDER), "--pretty"],
            check=True,
            capture_output=True,
            text=True,
        )
        document = json.loads(result.stdout)
        if not isinstance(document, dict) or document.get("schema_version") != 1 or not isinstance(document.get("monitors"), list):
            raise RuntimeError("wallpaper provider returned an unsupported document")
        cache = cache_directory()
        ensure_safe_directory(cache)
    except (OSError, subprocess.CalledProcessError, json.JSONDecodeError, RuntimeError) as error:
        log(str(error))
        return 1

    wallust = shutil.which("wallust")
    failed = False
    for monitor in document["monitors"]:
        target: Path | None = None
        try:
            if not isinstance(monitor, dict) or not isinstance(monitor.get("name"), str):
                raise RuntimeError("malformed monitor record")
            name = monitor["name"]
            target = palette_path(cache, name)
            wallpaper = monitor.get("wallpaper")
            if not monitor.get("available") or not isinstance(wallpaper, str):
                remove_generated(target)
                continue
            image = Path(wallpaper)
            if not image.is_absolute() or not image.is_file() or not os.access(image, os.R_OK):
                remove_generated(target)
                continue
            image_stat = image.stat()
            if read_cached(target, name, wallpaper, image_stat):
                continue
            if wallust is None:
                # A changed wallpaper invalidates the old palette; no Wallust
                # means Quickshell should use its built-in fallback instead.
                remove_generated(target)
                continue
            extract_palette(wallust, wallpaper, name, image_stat, target)
            log(f"updated palette for {name}")
        except (OSError, RuntimeError, subprocess.SubprocessError) as error:
            failed = True
            log(f"{monitor.get('name', 'unknown') if isinstance(monitor, dict) else 'unknown'}: {error}")
            if target is not None:
                try:
                    remove_generated(target)
                except (OSError, RuntimeError) as cleanup_error:
                    log(f"could not clear stale palette: {cleanup_error}")

    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
