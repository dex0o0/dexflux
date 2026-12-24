#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
if (( EUID == 0 )); then
  echo "installer integration test skipped when run as root"
  exit 0
fi

FIXTURE="$ROOT/modules/installer-test-fixture"
[[ ! -e "$FIXTURE" && ! -L "$FIXTURE" ]] || {
  echo "test fixture already exists: $FIXTURE" >&2
  exit 1
}
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP" "$FIXTURE"' EXIT

export HOME="$TEMP/home"
mkdir -p "$HOME" "$TEMP/bin"
export PATH="$TEMP/bin:$PATH"

printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP/bin/busctl"
printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP/bin/systemctl"
chmod +x "$TEMP/bin/"*

TARGET="$HOME/.local/share/dexflux/modules/sleep-manager/SleepAction.sh"

# Dry-run must not create the installation target.
bash "$ROOT/install.sh" install --module sleep-manager --dry-run
[[ ! -e "$TARGET" ]]

# The installer copies only the files explicitly listed in the manifest.
mkdir -p "$FIXTURE/payload"
printf '#!/usr/bin/env bash\nexit 0\n' > "$FIXTURE/payload/allowed.sh"
printf '#!/usr/bin/env bash\nexit 0\n' > "$FIXTURE/payload/unlisted.sh"
printf 'allowed.sh|0755\n' > "$FIXTURE/manifest.tsv"
bash "$ROOT/install.sh" check installer-test-fixture
bash "$ROOT/install.sh" install --module installer-test-fixture
[[ -x "$HOME/.local/share/dexflux/modules/installer-test-fixture/allowed.sh" ]]
[[ ! -e "$HOME/.local/share/dexflux/modules/installer-test-fixture/unlisted.sh" ]]
bash "$ROOT/install.sh" restore latest
[[ ! -e "$HOME/.local/share/dexflux/modules/installer-test-fixture" ]]

# Reject malformed, duplicate, traversal, and privilege-bearing manifest entries.
printf 'allowed.sh|0755|unexpected\n' > "$FIXTURE/manifest.tsv"
if bash "$ROOT/install.sh" check installer-test-fixture; then
  echo "installer accepted an extra manifest field" >&2
  exit 1
fi

printf 'allowed.sh|0755\nallowed.sh|0755\n' > "$FIXTURE/manifest.tsv"
if bash "$ROOT/install.sh" check installer-test-fixture; then
  echo "installer accepted a duplicate manifest path" >&2
  exit 1
fi

printf '../outside.sh|0755\n' > "$FIXTURE/manifest.tsv"
if bash "$ROOT/install.sh" check installer-test-fixture; then
  echo "installer accepted a path traversal entry" >&2
  exit 1
fi

printf 'allowed.sh|4755\n' > "$FIXTURE/manifest.tsv"
if bash "$ROOT/install.sh" check installer-test-fixture; then
  echo "installer accepted setuid permissions" >&2
  exit 1
fi

# Reject symlinked parent directories, not just symlinked leaf files.
mkdir -p "$TEMP/external"
printf '#!/usr/bin/env bash\nexit 0\n' > "$TEMP/external/escape.sh"
ln -s "$TEMP/external" "$FIXTURE/payload/linked"
printf 'linked/escape.sh|0755\n' > "$FIXTURE/manifest.tsv"
if bash "$ROOT/install.sh" check installer-test-fixture; then
  echo "installer accepted a symlinked payload directory" >&2
  exit 1
fi
rm "$FIXTURE/payload/linked"

# Normal install, edit detection, and explicit forced restore.
bash "$ROOT/install.sh" install --module sleep-manager
[[ -x "$TARGET" ]]

printf 'modified after install\n' > "$TARGET"
if bash "$ROOT/install.sh" restore latest; then
  echo "restore unexpectedly overwrote a modified module" >&2
  exit 1
fi
bash "$ROOT/install.sh" restore latest --force
[[ ! -e "$TARGET" ]]

# Replacing an existing module must preserve and restore the prior contents.
mkdir -p "$(dirname -- "$TARGET")"
printf 'user-owned original\n' > "$TARGET"
bash "$ROOT/install.sh" install --module sleep-manager
[[ -x "$TARGET" ]]
bash "$ROOT/install.sh" restore latest
[[ "$(cat "$TARGET")" == "user-owned original" ]]

# A symlink substituted for the backed-up directory must never be restored.
printf 'another original\n' > "$TARGET"
bash "$ROOT/install.sh" install --module sleep-manager
BACKUP_ROOT="$HOME/.local/state/dexflux/backups"
LATEST_BACKUP="$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %p\n' | sort -n | tail -n 1 | cut -d ' ' -f2-)"
BACKUP_ID="$(basename -- "$LATEST_BACKUP")"
mv "$LATEST_BACKUP/previous" "$LATEST_BACKUP/previous.saved"
ln -s "$TEMP/external" "$LATEST_BACKUP/previous"
if bash "$ROOT/install.sh" restore "$BACKUP_ID"; then
  echo "restore accepted a symlinked previous-module backup" >&2
  exit 1
fi
rm "$LATEST_BACKUP/previous"
mv "$LATEST_BACKUP/previous.saved" "$LATEST_BACKUP/previous"
bash "$ROOT/install.sh" restore "$BACKUP_ID"
[[ "$(cat "$TARGET")" == "another original" ]]

echo "installer integration tests passed"
