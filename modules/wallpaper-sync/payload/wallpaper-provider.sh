#!/usr/bin/env bash
set -Eeuo pipefail

die() {
  printf 'dexflux-wallpaper-provider: error: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Read the active wallpaper on every connected Awww monitor.

Usage:
  wallpaper-provider.sh [--monitor NAME] [--check] [--pretty]

Options:
  --monitor NAME  Return only the named monitor.
  --check         Fail if a selected wallpaper is missing or unreadable.
  --pretty        Pretty-print the JSON response.

Output:
  A versioned JSON document on standard output. This command is read-only.
USAGE
}

monitor=""
pretty=0
check_only=0
while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --monitor)
      [[ "$#" -ge 2 && -n "$2" ]] || die "--monitor requires a name"
      monitor="$2"
      shift 2
      ;;
    --check) check_only=1; shift ;;
    --pretty) pretty=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
done

(( EUID != 0 )) || die "refusing to run as root"
command -v awww >/dev/null 2>&1 || die "required command not found: awww"
command -v python3 >/dev/null 2>&1 || die "required command not found: python3"

query_json="$(awww query -j)" || die "awww query failed"
[[ -n "$query_json" ]] || die "awww returned an empty response"

export DEXFLUX_WALLPAPER_MONITOR="$monitor"
export DEXFLUX_WALLPAPER_PRETTY="$pretty"
export DEXFLUX_WALLPAPER_CHECK="$check_only"

python3 -c '
import json
import os
import sys

try:
    payload = json.loads(sys.argv[1])
except (IndexError, json.JSONDecodeError) as error:
    print(f"dexflux-wallpaper-provider: error: invalid Awww JSON: {error}", file=sys.stderr)
    raise SystemExit(1)

if not isinstance(payload, dict) or not payload:
    print("dexflux-wallpaper-provider: error: expected a non-empty Awww output object", file=sys.stderr)
    raise SystemExit(1)

monitors = []
seen = set()
for group in payload.values():
    if not isinstance(group, list):
        print("dexflux-wallpaper-provider: error: malformed Awww output group", file=sys.stderr)
        raise SystemExit(1)
    for output in group:
        if not isinstance(output, dict) or not isinstance(output.get("name"), str):
            print("dexflux-wallpaper-provider: error: malformed monitor entry", file=sys.stderr)
            raise SystemExit(1)
        name = output["name"]
        if not name or name in seen:
            print(f"dexflux-wallpaper-provider: error: empty or duplicate monitor name: {name!r}", file=sys.stderr)
            raise SystemExit(1)
        seen.add(name)

        width, height, scale = output.get("width"), output.get("height"), output.get("scale")
        if not isinstance(width, int) or width <= 0 or not isinstance(height, int) or height <= 0:
            print(f"dexflux-wallpaper-provider: error: invalid dimensions for monitor: {name}", file=sys.stderr)
            raise SystemExit(1)
        if not isinstance(scale, (int, float)) or scale <= 0:
            print(f"dexflux-wallpaper-provider: error: invalid scale for monitor: {name}", file=sys.stderr)
            raise SystemExit(1)

        displaying = output.get("displaying")
        image = displaying.get("image") if isinstance(displaying, dict) else None
        if image is not None and (not isinstance(image, str) or not os.path.isabs(image)):
            print(f"dexflux-wallpaper-provider: error: invalid wallpaper path for monitor: {name}", file=sys.stderr)
            raise SystemExit(1)
        available = bool(image and os.path.isfile(image) and os.access(image, os.R_OK))
        monitors.append({
            "name": name, "width": width, "height": height, "scale": scale,
            "wallpaper": image, "available": available,
        })

requested = os.environ.get("DEXFLUX_WALLPAPER_MONITOR", "")
if requested:
    monitors = [item for item in monitors if item["name"] == requested]
    if not monitors:
        print(f"dexflux-wallpaper-provider: error: monitor not found: {requested}", file=sys.stderr)
        raise SystemExit(1)

if not monitors:
    print("dexflux-wallpaper-provider: error: Awww reported no connected monitors", file=sys.stderr)
    raise SystemExit(1)

missing = [item["name"] for item in monitors if not item["available"]]
if os.environ.get("DEXFLUX_WALLPAPER_CHECK") == "1" and missing:
    print("dexflux-wallpaper-provider: error: wallpaper unavailable for monitor(s): " + ", ".join(missing), file=sys.stderr)
    raise SystemExit(1)

result = {"schema_version": 1, "provider": "awww", "monitor_count": len(monitors), "monitors": monitors}
indent = 2 if os.environ.get("DEXFLUX_WALLPAPER_PRETTY") == "1" else None
print(json.dumps(result, ensure_ascii=False, indent=indent))
' "$query_json"
