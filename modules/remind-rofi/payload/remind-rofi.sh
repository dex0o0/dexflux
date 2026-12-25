#!/usr/bin/env bash
set -Eeuo pipefail

REMIND_BIN="${DEXFLUX_REMIND_BIN:-$HOME/.local/bin/remind}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"
THEME="${DEXFLUX_REMIND_THEME:-$CONFIG_HOME/rofi/remind.rasi}"

notify() {
  notify-send -a DexFlux "Remind" "$1" || true
}

rofi_menu() {
  if [[ -f "$THEME" ]]; then
    rofi "$@" -theme "$THEME"
  else
    rofi "$@"
  fi
}

check_dependencies() {
  local command_name
  for command_name in rofi jq notify-send; do
    command -v "$command_name" >/dev/null 2>&1 || {
      printf 'dexflux-remind: missing command: %s\n' "$command_name" >&2
      return 1
    }
  done
  [[ -x "$REMIND_BIN" ]] || {
    printf 'dexflux-remind: reminder CLI is not executable: %s\n' "$REMIND_BIN" >&2
    return 1
  }
}

list_reminders() {
  local reminders entries
  reminders="$("$REMIND_BIN" ls --json)" || {
    notify "Could not load reminders."
    return 1
  }

  entries="$(jq -r '.[] | "\(.message)  [\(.status)]  \(.scheduled_at)"' <<< "$reminders")" || {
    notify "The reminder CLI returned invalid JSON."
    return 1
  }

  if [[ -z "$entries" ]]; then
    rofi -e "No reminders found."
    return 0
  fi

  printf '%s\n' "$entries" | rofi_menu -dmenu -i -p "Reminders" >/dev/null
}

add_reminder() {
  local message mode duration datetime
  message="$(rofi_menu -dmenu -i -p "Reminder message")" || return 0
  [[ -n "$message" ]] || return 0

  mode="$(printf '%s\n' "In a duration" "At a specific time" |
    rofi_menu -dmenu -i -p "Schedule")" || return 0

  case "$mode" in
    "In a duration")
      duration="$(rofi_menu -dmenu -i -p "Duration (e.g. 10m, 2h, 1d)")" || return 0
      [[ -n "$duration" ]] || return 0
      if "$REMIND_BIN" add "$message" --in "$duration"; then
        notify "Reminder added successfully."
      else
        notify "Failed to add reminder."
        return 1
      fi
      ;;
    "At a specific time")
      datetime="$(rofi_menu -dmenu -i -p "Date and time")" || return 0
      [[ -n "$datetime" ]] || return 0
      if "$REMIND_BIN" add "$message" --at "$datetime"; then
        notify "Reminder added successfully."
      else
        notify "Failed to add reminder."
        return 1
      fi
      ;;
    *)
      return 0
      ;;
  esac
}

remove_reminder() {
  local reminders count selected id confirmation
  reminders="$("$REMIND_BIN" ls --json)" || {
    notify "Could not load reminders."
    return 1
  }

  count="$(jq 'length' <<< "$reminders")" || return 1
  if [[ "$count" -eq 0 ]]; then
    rofi -e "No reminders to remove."
    return 0
  fi

  selected="$(jq -r '.[] | "\(.id)\t\(.message)  [\(.status)]  \(.scheduled_at)"' <<< "$reminders" |
    rofi_menu -dmenu -i -p "Remove reminder" -format s)" || return 0
  [[ -n "$selected" ]] || return 0

  id="${selected%%$'\t'*}"
  confirmation="$(printf '%s\n' "Yes" "No" |
    rofi_menu -dmenu -i -p "Delete this reminder?")" || return 0
  [[ "$confirmation" == "Yes" ]] || return 0

  if "$REMIND_BIN" rm "$id"; then
    notify "Reminder removed successfully."
  else
    notify "Failed to remove reminder."
    return 1
  fi
}

main() {
  if [[ "${1:-}" == "--check" ]]; then
    check_dependencies
    printf 'DexFlux reminder module: ready\n'
    return 0
  fi

  check_dependencies || {
    notify "Reminder dependencies are missing. Run with --check for details."
    return 1
  }

  local choice
  choice="$(printf '%s\n' "Add reminder" "List reminders" "Remove reminder" "Exit" |
    rofi_menu -dmenu -i -p "Remind")" || return 0

  case "$choice" in
    "Add reminder") add_reminder ;;
    "List reminders") list_reminders ;;
    "Remove reminder") remove_reminder ;;
    "Exit"|"") return 0 ;;
    *) return 0 ;;
  esac
}

main "$@"
