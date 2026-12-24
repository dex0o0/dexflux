#!/usr/bin/env bash

REMIND="$HOME/.local/bin/remind"
THEME="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/remind.rasi"

list_reminders() {
  local reminders
  reminders=$("$REMIND" ls --json) || return 1

  local entries
  entries=$(jq -r '.[] | "\(.message)  [\(.status)]  \(.scheduled_at)"' <<<"$reminders")

  if [[ -z "$entries" ]]; then
    rofi -e "No reminders found."
    return
  fi

  printf '%s\n' "$entries" | rofi -dmenu -i -p "Reminders" -theme "$THEME"
}

add_reminder() {
  local message
  message=$(rofi -dmenu -i -p "Reminder message" -theme "$THEME")
  [[ -z "$message" ]] && return

  local mode
  mode=$(printf "In a duration\nAt a specific time" | rofi -dmenu -i -p "Schedule" -theme "$THEME")

  case "$mode" in
  "In a duration")
    local duration
    duration=$(rofi -dmenu -i -p "Duration (e.g. 10m, 2h, 1d)" -theme "$THEME")
    [[ -z "$duration" ]] && return

    "$REMIND" add "$message" --in "$duration"
    ;;

  "At a specific time")
    local datetime
    datetime=$(rofi -dmenu -i -p "Date and time" -theme "$THEME")
    [[ -z "$datetime" ]] && return

    "$REMIND" add "$message" --at "$datetime"
    ;;

  *)
    return
    ;;
  esac

  if [[ $? -eq 0 ]]; then
    notify-send "Remind" "Reminder added successfully."
  else
    notify-send "Remind" "Failed to add reminder."
  fi
}

remove_reminder() {
  local reminders
  reminders=$("$REMIND" ls --json) || return 1

  local count
  count=$(jq 'length' <<<"$reminders")

  if [[ "$count" -eq 0 ]]; then
    rofi -e "No reminders to remove."
    return
  fi

  local selected
  selected=$(jq -r '.[] | "\(.id)\t\(.message)  [\(.status)]  \(.scheduled_at)"' <<<"$reminders" |
    rofi -dmenu -i -p "Remove reminder" -format 's' -theme "$THEME")

  [[ -z "$selected" ]] && return

  local id="${selected%%$'\t'*}"
  local confirmation
  confirmation=$(printf "Yes\nNo" | rofi -dmenu -i -p "Delete this reminder?" -theme "$THEME")

  [[ "$confirmation" != "Yes" ]] && return

  if "$REMIND" rm "$id"; then
    notify-send "Remind" "Reminder removed successfully."
  else
    notify-send "Remind" "Failed to remove reminder."
  fi
}

main_menu() {
  local options="Add reminder\nList reminders\nRemove reminder\nExit"

  local choice
  choice=$(printf "%b" "$options" | rofi -dmenu -i -p "Remind" -theme "$THEME")

  case "$choice" in
  "Add reminder")
    add_reminder
    ;;
  "List reminders")
    list_reminders
    ;;
  "Remove reminder")
    remove_reminder
    ;;
  "Exit" | "")
    exit 0
    ;;
  esac
}
main_menu
