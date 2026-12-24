#!/bin/bash

notif="$HOME/.config/swaync/images"

STATE=$(hyprctl -j getoption decoration:blur:passes | jq -r '.int')

if [[ "$STATE" == "2" ]]; then
  hyprctl eval 'hl.config({ decoration = { blur = { size = 2, passes = 1 } } })'
  notify-send -e -u low -i "$notif/note.png" "Less Blur"
else
  hyprctl eval 'hl.config({ decoration = { blur = { size = 20, passes = 2 } } })'
  notify-send -e -u low -i "$notif/ja.png" "Normal Blur"
fi
