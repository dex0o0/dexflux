#!/bin/bash

defaults="$HOME/.config/hypr/UserConfigs/user-defaults.lua"
rofi_theme="$HOME/.config/rofi/config-search.rasi"

if [[ ! -f "$defaults" ]]; then
    notify-send "Rofi Search" "user-defaults.lua not found"
    exit 1
fi

search_engine=$(sed -nE 's/^[[:space:]]*search_engine[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$defaults" | head -n1)

if [[ -z "$search_engine" ]]; then
    notify-send "Rofi Search" "Search engine is not configured"
    exit 1
fi

query=$(rofi -dmenu -i -config "$rofi_theme" -mesg "Search the web")

[[ -z "$query" ]] && exit 0

encoded=$(python -c 'import sys, urllib.parse; print(urllib.parse.quote_plus(sys.argv[1]))' "$query")

url="${search_engine//\{\}/$encoded}"
xdg-open "$url"
