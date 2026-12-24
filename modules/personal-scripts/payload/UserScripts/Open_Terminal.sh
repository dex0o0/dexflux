#! /bin/bash

ACTIV_WINDOW=$(hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name')

MONITOR_TARGET="HDMI-A-1"

if [ "$ACTIV_WINDOW" == "$MONITOR_TARGET" ]; then
  foot -c ~/.config/foot/foot-32inch.ini &
else
  foot &
fi
