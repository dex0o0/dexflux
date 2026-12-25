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

# Preserve the real utility paths before installing one-shot fault injectors.
export DEXFLUX_REAL_MV="$(command -v mv)"
export DEXFLUX_REAL_INSTALL="$(command -v install)"
export DEXFLUX_REAL_MKTEMP="$(command -v mktemp)"
export DEXFLUX_MODULE_ROOT="$HOME/.local/share/dexflux/modules"
export DEXFLUX_BACKUP_ROOT="$HOME/.local/state/dexflux/backups"
export DEXFLUX_FAIL_MARKER="$TEMP/fault-injector-fired"

cat > "$TEMP/bin/mv" <<'MV_WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == -- ]]; then
  shift
fi
should_fail=0
fail_marker="$DEXFLUX_FAIL_MARKER"
case "${DEXFLUX_FAIL_MV:-}" in
  activate-stage)
    [[ "${1:-}" == "$DEXFLUX_MODULE_ROOT"/.stage.* &&
       "${2:-}" == "$DEXFLUX_MODULE_ROOT/sleep-manager" ]] && should_fail=1
    ;;
  activation-rollback)
    if [[ "${1:-}" == "$DEXFLUX_MODULE_ROOT"/.stage.* &&
          "${2:-}" == "$DEXFLUX_MODULE_ROOT/sleep-manager" ]]; then
      should_fail=1
      fail_marker="$DEXFLUX_FAIL_MARKER.stage"
    elif [[ "${1:-}" == "$DEXFLUX_BACKUP_ROOT/"*"/previous" &&
            "${2:-}" == "$DEXFLUX_MODULE_ROOT/sleep-manager" ]]; then
      should_fail=1
      fail_marker="$DEXFLUX_FAIL_MARKER.rollback"
    fi
    ;;
  install-metadata)
    [[ "${1:-}" == "$DEXFLUX_BACKUP_ROOT/"*"/.manifest.tmp" &&
       "${2:-}" == "$DEXFLUX_BACKUP_ROOT/"*"/manifest.tsv" ]] && should_fail=1
    ;;
  restore-metadata)
    [[ "${1:-}" == "$DEXFLUX_BACKUP_ROOT/"*"/.restored.tmp" &&
       "${2:-}" == "$DEXFLUX_BACKUP_ROOT/"*"/.restored" ]] && should_fail=1
    ;;
esac
if (( should_fail )) && [[ ! -e "$fail_marker" ]]; then
  : > "$fail_marker"
  exit 73
fi
exec "$DEXFLUX_REAL_MV" "$@"
MV_WRAPPER

cat > "$TEMP/bin/install" <<'INSTALL_WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${DEXFLUX_FAIL_INSTALL:-}" == staging ]]; then
  exit 73
fi
exec "$DEXFLUX_REAL_INSTALL" "$@"
INSTALL_WRAPPER

cat > "$TEMP/bin/mktemp" <<'MKTEMP_WRAPPER'
#!/usr/bin/env bash
set -euo pipefail
if [[ "${DEXFLUX_FAIL_MKTEMP:-}" == backup &&
      "${1:-}" == -d &&
      "${2:-}" == "$DEXFLUX_BACKUP_ROOT/"* ]]; then
  exit 73
fi
exec "$DEXFLUX_REAL_MKTEMP" "$@"
MKTEMP_WRAPPER
chmod +x "$TEMP/bin/mv" "$TEMP/bin/install" "$TEMP/bin/mktemp"

TARGET="$HOME/.local/share/dexflux/modules/sleep-manager/SleepAction.sh"

# Dry-run must not create the installation target.
bash "$ROOT/install.sh" install --module sleep-manager --dry-run
[[ ! -e "$TARGET" ]]

# The installer copies only the files explicitly listed in the manifest.
mkdir -p "$FIXTURE/payload/nested"
printf '#!/usr/bin/env bash\nexit 0\n' > "$FIXTURE/payload/allowed.sh"
printf 'nested file with spaces\n' > "$FIXTURE/payload/nested/file with space.txt"
printf '#!/usr/bin/env bash\nexit 0\n' > "$FIXTURE/payload/unlisted.sh"
printf '# dexflux-manifest-v1\nallowed.sh|0755\nnested/file with space.txt|0644\n' > "$FIXTURE/manifest.tsv"
bash "$ROOT/install.sh" check installer-test-fixture
bash "$ROOT/install.sh" install --module installer-test-fixture
[[ -x "$HOME/.local/share/dexflux/modules/installer-test-fixture/allowed.sh" ]]
[[ -f "$HOME/.local/share/dexflux/modules/installer-test-fixture/nested/file with space.txt" ]]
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

# Failure injection: staging failure leaves the previous installation untouched.
backup_count() {
  find "$DEXFLUX_BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d | wc -l
}
assert_no_staging_dirs() {
  local candidate
  for candidate in "$DEXFLUX_MODULE_ROOT"/.stage.*; do
    [[ ! -e "$candidate" && ! -L "$candidate" ]] || {
      echo "staging directory leaked after failure: $candidate" >&2
      return 1
    }
  done
}

BEFORE_BACKUPS="$(backup_count)"
export DEXFLUX_FAIL_INSTALL=staging
if bash "$ROOT/install.sh" install --module sleep-manager; then
  echo "installer did not report an injected staging failure" >&2
  exit 1
fi
unset DEXFLUX_FAIL_INSTALL
[[ "$(cat "$TARGET")" == "another original" ]]
[[ "$(backup_count)" -eq "$BEFORE_BACKUPS" ]]
assert_no_staging_dirs

# Failure to create the backup directory must also clean the completed stage.
export DEXFLUX_FAIL_MKTEMP=backup
if bash "$ROOT/install.sh" install --module sleep-manager; then
  echo "installer did not report an injected backup-creation failure" >&2
  exit 1
fi
unset DEXFLUX_FAIL_MKTEMP
[[ "$(cat "$TARGET")" == "another original" ]]
[[ "$(backup_count)" -eq "$BEFORE_BACKUPS" ]]
assert_no_staging_dirs

# Activation failure must restore the old module and remove the empty transaction.
rm -f "$DEXFLUX_FAIL_MARKER"
export DEXFLUX_FAIL_MV=activate-stage
if bash "$ROOT/install.sh" install --module sleep-manager; then
  echo "installer did not report an injected activation failure" >&2
  exit 1
fi
unset DEXFLUX_FAIL_MV
[[ "$(cat "$TARGET")" == "another original" ]]
[[ "$(backup_count)" -eq "$BEFORE_BACKUPS" ]]
assert_no_staging_dirs

# If rollback itself fails, keep the previous module in the backup for recovery.
rm -f "$DEXFLUX_FAIL_MARKER" "$DEXFLUX_FAIL_MARKER.stage" "$DEXFLUX_FAIL_MARKER.rollback"
export DEXFLUX_FAIL_MV=activation-rollback
if bash "$ROOT/install.sh" install --module sleep-manager; then
  echo "installer did not report injected activation and rollback failures" >&2
  exit 1
fi
unset DEXFLUX_FAIL_MV
RECOVERY_BACKUP_ID="$(find "$DEXFLUX_BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' | sort -n | tail -n 1 | cut -d ' ' -f 2-)"
RECOVERY_BACKUP="$DEXFLUX_BACKUP_ROOT/$RECOVERY_BACKUP_ID"
[[ ! -e "$TARGET" ]]
[[ -d "$RECOVERY_BACKUP/previous" && ! -L "$RECOVERY_BACKUP/previous" ]]
[[ "$(cat "$RECOVERY_BACKUP/previous/SleepAction.sh")" == "another original" ]]
[[ "$(backup_count)" -eq "$((BEFORE_BACKUPS + 1))" ]]
assert_no_staging_dirs
"$DEXFLUX_REAL_MV" -- "$RECOVERY_BACKUP/previous" "$DEXFLUX_MODULE_ROOT/sleep-manager"
rm -rf -- "$RECOVERY_BACKUP"
[[ "$(cat "$TARGET")" == "another original" ]]

# Metadata failure after activation must not discard the previous module.
rm -f "$DEXFLUX_FAIL_MARKER"
export DEXFLUX_FAIL_MV=install-metadata
if bash "$ROOT/install.sh" install --module sleep-manager; then
  echo "installer did not report an injected metadata failure" >&2
  exit 1
fi
unset DEXFLUX_FAIL_MV
[[ "$(cat "$TARGET")" == "another original" ]]
[[ "$(backup_count)" -eq "$BEFORE_BACKUPS" ]]
assert_no_staging_dirs

# A failed restore marker write must roll back cleanly and remain retryable.
bash "$ROOT/install.sh" install --module sleep-manager
RESTORE_BACKUP_ID="$(find "$DEXFLUX_BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' | sort -n | tail -n 1 | cut -d ' ' -f 2-)"
RESTORE_BACKUP="$DEXFLUX_BACKUP_ROOT/$RESTORE_BACKUP_ID"
cp -- "$TARGET" "$TEMP/current-installed-module"
rm -f "$DEXFLUX_FAIL_MARKER"
export DEXFLUX_FAIL_MV=restore-metadata
if bash "$ROOT/install.sh" restore "$RESTORE_BACKUP_ID"; then
  echo "restore did not report an injected metadata failure" >&2
  exit 1
fi
unset DEXFLUX_FAIL_MV
cmp -s -- "$TARGET" "$TEMP/current-installed-module"
[[ -d "$RESTORE_BACKUP/previous" && ! -L "$RESTORE_BACKUP/previous" ]]
[[ ! -e "$RESTORE_BACKUP/.current" ]]
[[ ! -e "$RESTORE_BACKUP/.restored.tmp" ]]
bash "$ROOT/install.sh" restore "$RESTORE_BACKUP_ID"
[[ "$(cat "$TARGET")" == "another original" ]]


# The installer fixture intentionally has a malformed manifest at this point.
# Remove it before doctor scans the repository's module manifests.
rm -rf -- "$FIXTURE"

# Doctor separates DexFlux-managed module packages from existing desktop integrations.
unset XDG_DATA_HOME XDG_STATE_HOME XDG_CONFIG_HOME XDG_CACHE_HOME
CONFIG_ROOT="$HOME/.config"
mkdir -p \
  "$CONFIG_ROOT/hypr/scripts" \
  "$CONFIG_ROOT/rofi" \
  "$CONFIG_ROOT/quickshell" \
  "$CONFIG_ROOT/waybar" \
  "$HOME/.local/bin" \
  "$HOME/.local/state/dexflux/wallpaper" \
  "$HOME/.local/share/dexflux/modules/quickshell/quickshell"
: > "$CONFIG_ROOT/quickshell/shell.qml"
: > "$CONFIG_ROOT/hypr/hyprland.lua"
: > "$CONFIG_ROOT/rofi/config.rasi"
: > "$CONFIG_ROOT/rofi/remind.rasi"
: > "$HOME/.local/bin/brightness-control"
: > "$CONFIG_ROOT/hypr/scripts/SleepAction.sh"
printf '{"custom/dexflux-updates":{"exec":"waybar-updates.py"}}\n' > "$CONFIG_ROOT/waybar/config.jsonc"
: > "$TEMP/wallpaper.png"
ln -s "$TEMP/wallpaper.png" "$HOME/.local/state/dexflux/wallpaper/current"
: > "$HOME/.local/share/dexflux/modules/quickshell/quickshell/shell.qml"
ln -s "$HOME/.local/share/dexflux/modules/quickshell/quickshell" "$CONFIG_ROOT/quickshell/dexflux"
mkdir -p "$HOME/.local/state/dexflux/installed"
QUICKSHELL_HASH="$(tar -C "$HOME/.local/share/dexflux/modules" -cf - quickshell | sha256sum | cut -d ' ' -f 1)"
printf 'v1|quickshell|%s\n' "$QUICKSHELL_HASH" > "$HOME/.local/state/dexflux/installed/quickshell.tsv"

BEFORE_DOCTOR="$(sha256sum "$CONFIG_ROOT/hypr/hyprland.lua" "$CONFIG_ROOT/rofi/config.rasi" "$CONFIG_ROOT/waybar/config.jsonc")"
bash "$ROOT/scripts/dexflux" doctor --json > "$TEMP/doctor.json" || true
AFTER_DOCTOR="$(sha256sum "$CONFIG_ROOT/hypr/hyprland.lua" "$CONFIG_ROOT/rofi/config.rasi" "$CONFIG_ROOT/waybar/config.jsonc")"
[[ "$BEFORE_DOCTOR" == "$AFTER_DOCTOR" ]]
python3 - "$TEMP/doctor.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    report = json.load(stream)
modules = {module["name"]: module for module in report["modules"]}
expected = {
    "hyprland-config": "external",
    "hyprtools": "external",
    "personal-scripts": "external",
    "quickshell": "linked",
    "remind-rofi": "external",
    "rofi-config": "external",
    "sleep-manager": "external",
    "wallpaper-sync": "external",
    "waybar-updates": "external",
}
for name, status in expected.items():
    actual = modules[name]["integration_status"]
    assert actual == status, f"{name}: expected {status}, got {actual}"
    assert modules[name]["integration_paths"], f"{name}: missing evidence paths"
assert modules["hyprland-config"]["managed_status"] == "not-installed"
assert modules["hyprland-config"]["installed"] is False
assert modules["quickshell"]["managed_status"] == "managed"
PY

# Existing default Quickshell files are detected as external without the
# DexFlux named-config symlink.
rm "$CONFIG_ROOT/quickshell/dexflux"
bash "$ROOT/scripts/dexflux" doctor --json > "$TEMP/doctor.json" || true
python3 - "$TEMP/doctor.json" "$CONFIG_ROOT/quickshell" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    report = json.load(stream)
quickshell = next(module for module in report["modules"] if module["name"] == "quickshell")
assert quickshell["integration_status"] == "external"
assert sys.argv[2] in quickshell["integration_paths"]
assert any(path.endswith("/shell.qml") for path in quickshell["integration_paths"])
PY
ln -s "$HOME/.local/share/dexflux/modules/quickshell/quickshell" "$CONFIG_ROOT/quickshell/dexflux"

# A Quickshell symlink to any other location is external, not DexFlux-linked.
rm "$CONFIG_ROOT/quickshell/dexflux"
mkdir -p "$TEMP/other-quickshell"
ln -s "$TEMP/other-quickshell" "$CONFIG_ROOT/quickshell/dexflux"
bash "$ROOT/scripts/dexflux" doctor --json > "$TEMP/doctor.json" || true
python3 - "$TEMP/doctor.json" "$CONFIG_ROOT/quickshell/dexflux" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    report = json.load(stream)
quickshell = next(module for module in report["modules"] if module["name"] == "quickshell")
assert quickshell["integration_status"] == "external"
assert quickshell["integration_paths"] == [sys.argv[2]]
PY

# Missing optional desktop configuration is a valid, reportable state too.
mkdir -p "$TEMP/empty-config"
XDG_CONFIG_HOME="$TEMP/empty-config" bash "$ROOT/scripts/dexflux" doctor --json > "$TEMP/doctor-empty.json" || true
python3 - "$TEMP/doctor-empty.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    report = json.load(stream)
modules = {module["name"]: module for module in report["modules"]}
for name in (
    "hyprland-config",
    "personal-scripts",
    "quickshell",
    "remind-rofi",
    "rofi-config",
    "sleep-manager",
    "waybar-updates",
):
    module = modules[name]
    assert module["integration_status"] == "not-detected", (
        f"{name}: expected not-detected, got {module['integration_status']}"
    )
    assert module["integration_paths"] == []
PY

echo "installer failure-injection tests passed"
echo "installer integration tests passed"
