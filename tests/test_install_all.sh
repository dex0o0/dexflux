#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
if (( EUID == 0 )); then
  echo "install --all test skipped when run as root"
  exit 0
fi

TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT
export HOME="$TEMP/home"
mkdir -p "$HOME" "$TEMP/bin"
export PATH="$TEMP/bin:$PATH"

# Supply harmless command stubs for module requirements so the test remains
# independent of the desktop packages installed on the CI runner.
for command_name in \
  hyprland lua git cargo qs hyprctl jq cava rofi notify-send \
  busctl systemctl awww strings rg realpath python3; do
  printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP/bin/$command_name"
  chmod 0755 "$TEMP/bin/$command_name"
done

MODULE_ROOT="$HOME/.local/share/dexflux/modules"
BACKUP_ROOT="$HOME/.local/state/dexflux/backups"

# The batch dry-run must validate and enumerate all modules without creating
# managed module directories or backup records.
bash "$ROOT/install.sh" install --all --dry-run
[[ ! -e "$MODULE_ROOT" ]]
[[ ! -e "$BACKUP_ROOT" ]]

# A real batch installs every repository module and records one backup for
# each module, including create-only backups for first-time installations.
bash "$ROOT/install.sh" install --all
expected_modules=(
  hyprland-config
  hyprtools
  personal-scripts
  quickshell
  remind-rofi
  rofi-config
  sleep-manager
  wallpaper-sync
  waybar-updates
)
for module in "${expected_modules[@]}"; do
  [[ -d "$MODULE_ROOT/$module" && ! -L "$MODULE_ROOT/$module" ]] || {
    echo "module was not installed: $module" >&2
    exit 1
  }
done

backup_count="$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l)"
[[ "$backup_count" -eq "${#expected_modules[@]}" ]] || {
  echo "expected ${#expected_modules[@]} backups, found $backup_count" >&2
  exit 1
}

# The two selection modes are mutually exclusive and invalid combinations
# must fail before touching the managed module tree.
if bash "$ROOT/install.sh" install --all --module sleep-manager --dry-run; then
  echo "installer accepted --all together with --module" >&2
  exit 1
fi

echo "install --all tests passed"
