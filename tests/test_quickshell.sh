#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
SCRIPT="$ROOT/modules/quickshell/payload/quickshell.sh"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT

export HOME="$TEMP/home"
export XDG_CONFIG_HOME="$TEMP/config"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

RELATIVE_XDG="$(XDG_CONFIG_HOME=relative-config bash "$SCRIPT" link --dry-run)"
[[ "$RELATIVE_XDG" == *"$HOME/.config/quickshell/dexflux"* ]]
[[ ! -e "$HOME/relative-config" ]]

DRY_RUN="$(bash "$SCRIPT" link --dry-run)"
[[ "$DRY_RUN" == *"would create $XDG_CONFIG_HOME/quickshell/dexflux"* ]]
[[ ! -e "$XDG_CONFIG_HOME/quickshell" ]]
[[ ! -e "$XDG_CONFIG_HOME/dexflux/quickshell/config.json" ]]

bash "$SCRIPT" link
LINK="$XDG_CONFIG_HOME/quickshell/dexflux"
USER_CONFIG="$XDG_CONFIG_HOME/dexflux/quickshell/config.json"
[[ -L "$LINK" ]]
[[ "$(realpath -- "$LINK")" == "$(realpath -- "$ROOT/modules/quickshell/payload/quickshell")" ]]
[[ -f "$USER_CONFIG" ]]
cmp -s -- "$USER_CONFIG" "$ROOT/modules/quickshell/payload/quickshell/config.json"

printf '{"custom":true}\n' > "$USER_CONFIG"
bash "$SCRIPT" link
[[ "$(cat "$USER_CONFIG")" == '{"custom":true}' ]]

bash "$SCRIPT" unlink
mkdir -p "$LINK"
printf 'user data\n' > "$LINK/keep.txt"
if bash "$SCRIPT" link; then
  echo "Quickshell helper unexpectedly replaced a user-owned directory" >&2
  exit 1
fi
[[ "$(cat "$LINK/keep.txt")" == "user data" ]]
rm -rf -- "$LINK"

mkdir -p "$TEMP/other"
ln -s "$TEMP/other" "$LINK"
if bash "$SCRIPT" unlink; then
  echo "Quickshell helper unexpectedly removed an unrelated symlink" >&2
  exit 1
fi
[[ -L "$LINK" ]]
rm -- "$LINK"

bash "$SCRIPT" link
bash "$SCRIPT" unlink --dry-run
[[ -L "$LINK" ]]
bash "$SCRIPT" unlink
[[ ! -e "$LINK" && ! -L "$LINK" ]]
[[ -f "$USER_CONFIG" ]]
[[ "$(cat "$USER_CONFIG")" == '{"custom":true}' ]]
[[ -f "$ROOT/modules/quickshell/payload/quickshell/shell.qml" ]]

echo "quickshell integration tests passed"
