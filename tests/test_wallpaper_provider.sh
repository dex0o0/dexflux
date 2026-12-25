#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
SCRIPT="$ROOT/modules/wallpaper-sync/payload/wallpaper-provider.sh"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT

mkdir -p "$TEMP/bin" "$TEMP/home/wallpapers"
export HOME="$TEMP/home"
export PATH="$TEMP/bin:$PATH"
printf 'wallpaper one\n' > "$HOME/wallpapers/one.png"
printf 'wallpaper two\n' > "$HOME/wallpapers/two.png"
export MOCK_AWWW_JSON
MOCK_AWWW_JSON="$(python3 - "$HOME" <<'PY'
import json, sys
home = sys.argv[1]
print(json.dumps({"": [
    {"name": "eDP-1", "width": 1920, "height": 1080, "scale": 1, "displaying": {"image": f"{home}/wallpapers/one.png"}},
    {"name": "HDMI-A-1", "width": 1920, "height": 1080, "scale": 1, "displaying": {"image": f"{home}/wallpapers/two.png"}},
]}))
PY
)"
cat > "$TEMP/bin/awww" <<'MOCK'
#!/usr/bin/env bash
[[ "$*" == "query -j" ]] || exit 2
printf '%s\n' "$MOCK_AWWW_JSON"
MOCK
chmod +x "$TEMP/bin/awww"

ALL="$(bash "$SCRIPT" --pretty)"
python3 - "$ALL" "$HOME" <<'PY'
import json, sys
data = json.loads(sys.argv[1])
assert data["schema_version"] == 1 and data["provider"] == "awww"
assert data["monitor_count"] == 2
assert [item["name"] for item in data["monitors"]] == ["eDP-1", "HDMI-A-1"]
assert all(item["available"] for item in data["monitors"])
assert data["monitors"][0]["wallpaper"] == f"{sys.argv[2]}/wallpapers/one.png"
PY

ONE="$(bash "$SCRIPT" --monitor HDMI-A-1)"
python3 - "$ONE" "$HOME" <<'PY'
import json, sys
data = json.loads(sys.argv[1])
assert data["monitor_count"] == 1
assert data["monitors"][0]["name"] == "HDMI-A-1"
assert data["monitors"][0]["wallpaper"] == f"{sys.argv[2]}/wallpapers/two.png"
PY
bash "$SCRIPT" --check >/dev/null

if bash "$SCRIPT" --monitor DP-9 >/dev/null 2>&1; then
  echo "provider unexpectedly accepted an unknown monitor" >&2; exit 1
fi

export MOCK_AWWW_JSON='{"":[{"name":"eDP-1","width":1920,"height":1080,"scale":1,"displaying":{"image":"/missing/wallpaper.png"}}]}'
MISSING="$(bash "$SCRIPT")"
python3 - "$MISSING" <<'PY'
import json, sys
item = json.loads(sys.argv[1])["monitors"][0]
assert item["available"] is False and item["wallpaper"] == "/missing/wallpaper.png"
PY
if bash "$SCRIPT" --check >/dev/null 2>&1; then
  echo "provider --check unexpectedly accepted a missing wallpaper" >&2; exit 1
fi

export MOCK_AWWW_JSON='{"":[{"name":"eDP-1","width":1920,"height":1080,"scale":1,"displaying":{}}]}'
NO_WALLPAPER="$(bash "$SCRIPT")"
python3 - "$NO_WALLPAPER" <<'PY'
import json, sys
item = json.loads(sys.argv[1])["monitors"][0]
assert item["wallpaper"] is None and item["available"] is False
PY

export MOCK_AWWW_JSON='not-json'
if bash "$SCRIPT" >/dev/null 2>&1; then
  echo "provider unexpectedly accepted invalid JSON" >&2; exit 1
fi
export MOCK_AWWW_JSON='{"":[{"name":"eDP-1","width":1920,"height":1080,"scale":1},{"name":"eDP-1","width":1920,"height":1080,"scale":1}]}'
if bash "$SCRIPT" >/dev/null 2>&1; then
  echo "provider unexpectedly accepted duplicate monitor names" >&2; exit 1
fi

echo "wallpaper provider tests passed"
