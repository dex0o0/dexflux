#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
SCRIPT="$ROOT/modules/wallpaper-sync/payload/wallpaper-sync.sh"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT

mkdir -p "$TEMP/bin" "$TEMP/home/.cache/awww/0.12.1" "$TEMP/home/.cache/awww/0.14.0" "$TEMP/wallpapers"
export HOME="$TEMP/home"
export PATH="$TEMP/bin:$PATH"
export MOCK_MONITOR="eDP-1"
export MOCK_WALLUST_LOG="$TEMP/wallust.log"

cat > "$TEMP/bin/awww" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat > "$TEMP/bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
[[ "$*" == "monitors -j" ]] || exit 2
printf '[{"name":"%s","focused":true}]\n' "$MOCK_MONITOR"
MOCK
cat > "$TEMP/bin/jq" <<'MOCK'
#!/usr/bin/env bash
expected_filter='-er [.[] | select(.focused == true)][0].name'
[[ "$*" == "$expected_filter" ]] || exit 2

# Consume the complete input just like jq does. Leaving stdin unread makes
# hyprctl receive SIGPIPE under the production script's pipefail setting.
monitor_json="$(cat)"
[[ "$monitor_json" == *"\"name\":\"$MOCK_MONITOR\""* ]] || exit 1
[[ "$monitor_json" == *'"focused":true'* ]] || exit 1
printf '%s\n' "$MOCK_MONITOR"
MOCK
cat > "$TEMP/bin/strings" <<'MOCK'
#!/usr/bin/env bash
for argument in "$@"; do
  case "$argument" in
    -a|--) ;;
    *) cache_file="$argument" ;;
  esac
done
cat -- "$cache_file"
MOCK
cat > "$TEMP/bin/rg" <<'MOCK'
#!/usr/bin/env bash
while IFS= read -r line; do
  if [[ "$line" == /* ]]; then
    printf '%s\n' "$line"
    exit 0
  fi
done
exit 1
MOCK
cat > "$TEMP/bin/wallust" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$MOCK_WALLUST_LOG"
MOCK
chmod +x "$TEMP/bin/"*

OLD_WALLPAPER="$TEMP/wallpapers/old.png"
NEW_WALLPAPER="$TEMP/wallpapers/new image.png"
printf 'old image\n' > "$OLD_WALLPAPER"
printf 'new image\n' > "$NEW_WALLPAPER"

printf '%s\n' "$OLD_WALLPAPER" > "$HOME/.cache/awww/0.12.1/eDP-1"
printf '%s\n' "$NEW_WALLPAPER" > "$HOME/.cache/awww/0.14.0/eDP-1"
touch -t 200001010000 "$HOME/.cache/awww/0.12.1/eDP-1"

DRY_RUN="$(bash "$SCRIPT" --dry-run)"
[[ "$DRY_RUN" == *"$NEW_WALLPAPER"* ]]
[[ "$DRY_RUN" == *"$HOME/.local/state/dexflux/wallpaper/current"* ]]
[[ ! -e "$HOME/.local/state/dexflux" ]]

RELATIVE_XDG="$(XDG_CACHE_HOME=relative-cache XDG_STATE_HOME=relative-state bash "$SCRIPT" --dry-run)"
[[ "$RELATIVE_XDG" == *"$HOME/.local/state/dexflux/wallpaper/current"* ]]
[[ ! -e "$HOME/relative-cache" && ! -e "$HOME/relative-state" ]]

CHECK="$(bash "$SCRIPT" --check)"
[[ "$CHECK" == *"checks passed"* ]]
[[ ! -e "$HOME/.local/state/dexflux" ]]

bash "$SCRIPT" --wallust
CURRENT_LINK="$HOME/.local/state/dexflux/wallpaper/current"
[[ -L "$CURRENT_LINK" ]]
[[ "$(readlink "$CURRENT_LINK")" == "$NEW_WALLPAPER" ]]
[[ "$(cat "$MOCK_WALLUST_LOG")" == "run $NEW_WALLPAPER -s" ]]

# A regular file at the output path is user-owned and must not be replaced.
rm -- "$CURRENT_LINK"
printf 'keep this file\n' > "$CURRENT_LINK"
if bash "$SCRIPT"; then
  echo "wallpaper sync unexpectedly replaced a regular file" >&2
  exit 1
fi
[[ "$(cat "$CURRENT_LINK")" == "keep this file" ]]

# Symlinked state directories are rejected before anything is written.
rm -rf -- "$HOME/.local/state/dexflux"
mkdir -p "$TEMP/outside"
ln -s "$TEMP/outside" "$HOME/.local/state/dexflux"
if bash "$SCRIPT"; then
  echo "wallpaper sync unexpectedly followed a symlinked state directory" >&2
  exit 1
fi
[[ ! -e "$TEMP/outside/wallpaper" ]]

echo "wallpaper sync tests passed"
