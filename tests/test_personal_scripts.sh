#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
MODULE="$ROOT/modules/personal-scripts"
PAYLOAD="$MODULE/payload"

bash "$ROOT/install.sh" check personal-scripts
bash -n "$PAYLOAD/UserScripts/notes-ai"

python3 - "$MODULE" <<'PY'
import pathlib
import stat
import sys

module = pathlib.Path(sys.argv[1])
payload = module / "payload"
manifest = module / "manifest.tsv"

entries = {}
for line_number, raw in enumerate(manifest.read_text().splitlines(), 1):
    if not raw or raw.startswith("#"):
        continue
    fields = raw.split("|")
    if len(fields) != 2:
        raise SystemExit(f"manifest line {line_number}: expected path|mode")
    relative, mode_text = fields
    if relative in entries:
        raise SystemExit(f"duplicate manifest path: {relative}")
    if not mode_text.isdecimal() or len(mode_text) not in (3, 4):
        raise SystemExit(f"invalid mode for {relative}: {mode_text}")
    target = payload / relative
    if target.is_symlink() or not target.is_file():
        raise SystemExit(f"missing or unsafe payload: {relative}")
    expected_mode = int(mode_text, 8)
    actual_mode = stat.S_IMODE(target.stat().st_mode)
    if actual_mode != expected_mode:
        raise SystemExit(
            f"mode mismatch for {relative}: {actual_mode:04o} != {expected_mode:04o}"
        )
    entries[relative] = expected_mode

actual_files = {
    str(path.relative_to(payload))
    for path in payload.rglob("*")
    if path.is_file() or path.is_symlink()
}
if actual_files != set(entries):
    missing = sorted(actual_files - set(entries))
    unlisted = sorted(set(entries) - actual_files)
    raise SystemExit(f"payload/manifest mismatch; unlisted={missing}, missing={unlisted}")

if len(entries) != 81:
    raise SystemExit(f"expected 81 manifest entries (77 scripts + 2 binaries + 2 licenses), got {len(entries)}")

manual = [name for name in entries if name.startswith("manual-only/")]
if len(manual) != 9:
    raise SystemExit(f"expected 9 manual-only files, got {len(manual)}")
if any(entries[name] != 0o644 for name in manual):
    raise SystemExit("manual-only scripts must be installed as mode 0644")

weather = payload / "UserScripts/Weather.py"
compile(weather.read_text(), str(weather), "exec")
touchpad = payload / "scripts/TouchPad.py"
compile(touchpad.read_text(), str(touchpad), "exec")

for relative in ("scripts/brightness-control", "scripts/rofi-search"):
    binary = payload / relative
    if binary.read_bytes()[:4] != bytes.fromhex("7f454c46"):
        raise SystemExit(f"expected an ELF executable: {relative}")

for relative in ("UserScripts/SyncBlog.sh", "UserScripts/notes-ai"):
    text = (payload / relative).read_text()
    if "/home/ahmad" in text:
        raise SystemExit(f"old absolute home path remains in {relative}")

wallpaper = (payload / "UserScripts/WallpaperAutoChange.sh").read_text()
if "SPDX-License-Identifier: CC-BY-SA-4.0" not in wallpaper:
    raise SystemExit("ArchWiki-derived wallpaper script is missing its SPDX identifier")

for required in ("licenses/GPL-3.0.txt", "licenses/CC-BY-SA-4.0.txt"):
    if required not in entries:
        raise SystemExit(f"missing included third-party license: {required}")

print("personal scripts manifest and syntax checks passed")
PY

echo "personal scripts tests passed"
