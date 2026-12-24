#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
if (( EUID == 0 )); then
  echo "installer integration test skipped when run as root"
  exit 0
fi

TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT
export HOME="$TEMP/home"
mkdir -p "$HOME" "$TEMP/bin"
export PATH="$TEMP/bin:$PATH"

printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP/bin/busctl"
printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP/bin/systemctl"
chmod +x "$TEMP/bin/"*

TARGET="$HOME/.local/share/dexflux/modules/sleep-manager/SleepAction.sh"

bash "$ROOT/install.sh" install --module sleep-manager --dry-run
[[ ! -e "$TARGET" ]]

bash "$ROOT/install.sh" install --module sleep-manager
[[ -x "$TARGET" ]]

printf 'modified after install\n' > "$TARGET"
if bash "$ROOT/install.sh" restore latest; then
  echo "restore unexpectedly overwrote a modified module" >&2
  exit 1
fi
bash "$ROOT/install.sh" restore latest --force
[[ ! -e "$TARGET" ]]

mkdir -p "$(dirname -- "$TARGET")"
printf 'user-owned original\n' > "$TARGET"
bash "$ROOT/install.sh" install --module sleep-manager
[[ -x "$TARGET" ]]
bash "$ROOT/install.sh" restore latest
[[ "$(cat "$TARGET")" == "user-owned original" ]]

echo "installer integration tests passed"
