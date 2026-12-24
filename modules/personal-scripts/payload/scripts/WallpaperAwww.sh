#!/bin/bash
# HyprFlux — Wallpaper sync + dynamic Wallust colors

# cache_dir="$HOME/.cache/awww/"
cache_dir="$HOME/.cache/awww/0.12.1/"
# Get current focused monitor
current_monitor=$(hyprctl monitors | awk '/^Monitor/{name=$2} /focused: yes/{print name}')

# Full path to the cache file
cache_file="${cache_dir}${current_monitor}"

if [ -f "$cache_file" ]; then
  # Read wallpaper path from awww cache
  # wallpaper_path=$(grep -v 'Lanczos3' "$cache_file" | head -n 1)
  wallpaper_path=$(strings "$cache_file" | grep -E '^/' | head -n 1)
  if [ -f "$wallpaper_path" ]; then
    # Rofi wallpaper preview
    ln -sf "$wallpaper_path" "$HOME/.config/rofi/.current_wallpaper"

    # Wallpaper effects cache
    mkdir -p "$HOME/.config/hypr/wallpaper_effects"
    cp -f "$wallpaper_path" "$HOME/.config/hypr/wallpaper_effects/.wallpaper_current"

    # Extract colors from current wallpaper
    wallust run "$wallpaper_path" -s &
  fi
fi
