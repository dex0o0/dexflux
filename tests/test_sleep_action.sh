#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
SCRIPT="$ROOT/modules/sleep-manager/payload/SleepAction.sh"
TEMP="$(mktemp -d)"
trap 'rm -rf -- "$TEMP"' EXIT
mkdir -p "$TEMP/bin"

cat > "$TEMP/bin/busctl" <<'MOCK'
#!/usr/bin/env bash
method=""
for argument in "$@"; do method="$argument"; done
if [[ "$method" == CanSuspend && "$SUSPEND_DISABLED" == 1 ]]; then
  printf 's "no"\n'
else
  printf 's "yes"\n'
fi
MOCK

cat > "$TEMP/bin/systemctl" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$MOCK_SYSTEMCTL_LOG"
MOCK

cat > "$TEMP/bin/notify-send" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

chmod +x "$TEMP/bin/"*
export PATH="$TEMP/bin:$PATH"
export MOCK_SYSTEMCTL_LOG="$TEMP/systemctl.log"
export DEXFLUX_CMDLINE_FILE="$TEMP/cmdline"
export SUSPEND_DISABLED=0
: > "$MOCK_SYSTEMCTL_LOG"

printf 'quiet\n' > "$DEXFLUX_CMDLINE_FILE"
bash "$SCRIPT" suspend --check
[[ ! -s "$MOCK_SYSTEMCTL_LOG" ]]

if bash "$SCRIPT" hibernate --check; then
  echo "hibernate unexpectedly passed without resume=" >&2
  exit 1
fi

printf 'quiet resume=UUID=test-device\n' > "$DEXFLUX_CMDLINE_FILE"
export SUSPEND_DISABLED=1
bash "$SCRIPT" sleep
[[ "$(cat "$MOCK_SYSTEMCTL_LOG")" == "hibernate" ]]

printf 'quiet resume=UUID=test-device noresume\n' > "$DEXFLUX_CMDLINE_FILE"
if bash "$SCRIPT" hibernate --check; then
  echo "hibernate unexpectedly passed with noresume" >&2
  exit 1
fi
[[ "$(cat "$MOCK_SYSTEMCTL_LOG")" == "hibernate" ]]

echo "sleep-manager tests passed"
