#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
SCRIPT="$ROOT/modules/remind-rofi/payload/remind-rofi.sh"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT
mkdir -p "$TEMP/bin" "$TEMP/home/.local/bin"

cat > "$TEMP/bin/rofi" <<'MOCK'
#!/usr/bin/env bash
printf '%s' "${MOCK_ROFI_CHOICE:-Exit}"
MOCK

cat > "$TEMP/bin/jq" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat > "$TEMP/bin/notify-send" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat > "$TEMP/home/.local/bin/remind" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == ls ]]; then
  printf '[]\n'
  exit 0
fi
exit 0
MOCK

chmod +x "$TEMP/bin/"* "$TEMP/home/.local/bin/remind"
export HOME="$TEMP/home"
export PATH="$TEMP/bin:$PATH"
export DEXFLUX_REMIND_BIN="$HOME/.local/bin/remind"
export MOCK_ROFI_CHOICE=Exit

bash "$SCRIPT" --check
bash "$SCRIPT"

rm "$DEXFLUX_REMIND_BIN"
if bash "$SCRIPT" --check; then
  echo "module unexpectedly passed without its reminder CLI" >&2
  exit 1
fi

echo "remind-rofi tests passed"
