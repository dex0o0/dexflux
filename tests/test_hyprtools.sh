#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
SCRIPT="$ROOT/modules/hyprtools/payload/hyprtools.sh"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT
mkdir -p "$TEMP/bin" "$TEMP/home"

for command_name in git cargo; do
  cat > "$TEMP/bin/$command_name" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
  chmod +x "$TEMP/bin/$command_name"
done

export HOME="$TEMP/home"
export PATH="$TEMP/bin:$PATH"

bash "$SCRIPT" --check
RELATIVE_XDG="$(XDG_CACHE_HOME=relative-cache XDG_CONFIG_HOME=relative-config XDG_STATE_HOME=relative-state bash "$SCRIPT" build --dry-run)"
[[ "$RELATIVE_XDG" == *"$HOME/.cache/dexflux/hyprtools-target"* ]]
[[ ! -e "$HOME/relative-cache" && ! -e "$HOME/relative-config" && ! -e "$HOME/relative-state" ]]
bash "$SCRIPT" build --dry-run
bash "$SCRIPT" install --dry-run --enable-service

[[ ! -e "$HOME/.cache/dexflux" ]]
[[ ! -e "$HOME/.local/bin" ]]
[[ ! -e "$HOME/.config/rofi" ]]

echo "hyprtools module dry-run tests passed"
