#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
cd "$ROOT"

bash "$ROOT/install.sh" check rofi-config
python3 "$ROOT/tests/test_rofi_config.py"

if command -v rofi >/dev/null 2>&1; then
  payload="$ROOT/modules/rofi-config/payload"
  rofi -config "$payload/config.rasi" -dump-theme >/dev/null
  while IFS= read -r -d '' theme; do
    rofi -no-config -theme "$theme" -dump-theme >/dev/null
  done < <(find "$payload" -type f -name '*.rasi' ! -name 'master-config.rasi' -print0)
  echo "rofi parser checks passed"
else
  echo "rofi executable not installed; parser checks skipped"
fi

echo "rofi config module tests passed"
