#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
cd "$ROOT"

REAL_ROFI="$(command -v rofi || true)"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT

# The installer correctly checks runtime requirements. CI still needs to
# validate the package manifest even when Rofi itself is not installed.
if [[ -z "$REAL_ROFI" ]]; then
  mkdir -p "$TEMP/bin"
  cat > "$TEMP/bin/rofi" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
  chmod +x "$TEMP/bin/rofi"
  PATH="$TEMP/bin:$PATH"
  export PATH
fi

bash "$ROOT/install.sh" check rofi-config
python3 "$ROOT/tests/test_rofi_config.py"

if [[ -n "$REAL_ROFI" ]]; then
  payload="$ROOT/modules/rofi-config/payload"
  "$REAL_ROFI" -config "$payload/config.rasi" -dump-theme >/dev/null
  while IFS= read -r -d '' theme; do
    "$REAL_ROFI" -no-config -theme "$theme" -dump-theme >/dev/null
  done < <(find "$payload" -type f -name '*.rasi' ! -name 'master-config.rasi' -print0)
  echo "rofi parser checks passed"
else
  echo "rofi executable not installed; parser checks skipped"
fi

echo "rofi config module tests passed"
