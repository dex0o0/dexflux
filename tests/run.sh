#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
cd "$ROOT"

bash -n install.sh scripts/dexflux
while IFS= read -r -d '' script; do
  bash -n "$script"
done < <(find . -type f -name '*.sh' -not -path './.git/*' -print0)

python3 -m unittest discover -s tests -p 'test_*.py' -v
bash tests/test_sleep_action.sh
bash tests/test_installer.sh
bash tests/test_install_all.sh
bash tests/test_remind_rofi.sh
bash tests/test_hyprtools.sh
bash tests/test_wallpaper_sync.sh
bash tests/test_wallpaper_provider.sh
bash tests/test_personal_scripts.sh
bash tests/test_quickshell.sh
bash tests/test_rofi_config.sh

echo "all DexFlux tests passed"
