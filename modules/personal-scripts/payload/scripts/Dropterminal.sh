#!/usr/bin/env bash

# HyprFlux Dropdown Terminal
# Based on the original JaKooLit dropdown script
# Compatible with Hyprland Lua Dispatcher API

set -uo pipefail

# ─────────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────────

DEBUG=false

SPECIAL_WS="special:scratchpad"
ADDR_FILE="/tmp/dropdown_terminal_addr"

WIDTH_PERCENT=65
HEIGHT_PERCENT=50
X_PERCENT=20
Y_PERCENT=5

ANIMATION_DURATION=0
SLIDE_STEPS=1
SLIDE_DELAY=0

# ─────────────────────────────────────────────
# Arguments
# ─────────────────────────────────────────────

if [[ "${1:-}" == "-d" ]]; then
  DEBUG=true
  shift
fi

TERMINAL_CMD="${1:-foot}"

debug_echo() {
  [[ "$DEBUG" == true ]] && echo "[Dropdown] $*"
}

die() {
  echo "[Dropdown] ERROR: $*" >&2
  exit 1
}

for cmd in hyprctl jq sed; do
  command -v "$cmd" >/dev/null 2>&1 ||
    die "Missing dependency: $cmd"
done

# ─────────────────────────────────────────────
# Lua helpers
# ─────────────────────────────────────────────

lua_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

lua_dispatch() {
  hyprctl eval "$1" >/dev/null ||
    die "Hyprland Lua dispatcher failed: $1"
}

# ─────────────────────────────────────────────
# Window information
# ─────────────────────────────────────────────

get_clients() {
  hyprctl clients -j
}

window_exists() {
  local addr="$1"

  get_clients | jq -e \
    --arg addr "$addr" \
    'any(.[]; .address == $addr)' >/dev/null
}

get_terminal_address() {
  [[ -s "$ADDR_FILE" ]] || return 1

  local addr
  addr=$(<"$ADDR_FILE")

  if [[ -n "$addr" ]] &&
    get_clients | jq -e \
      --arg addr "$addr" '
                any(
                    .[];
                    .address == $addr
                    and (
                        ((.class // "") | ascii_downcase) == "foot"
                        or
                        ((.initialClass // "") | ascii_downcase) == "foot"
                    )
                )
            ' >/dev/null; then

    printf '%s\n' "$addr"
    return 0
  fi

  rm -f "$ADDR_FILE"
  return 1
}

terminal_in_special() {
  local addr="$1"

  get_clients | jq -e \
    --arg addr "$addr" \
    --arg ws "$SPECIAL_WS" '
            any(
                .[];
                .address == $addr
                and .workspace.name == $ws
            )
        ' >/dev/null
}

window_is_floating() {
  local addr="$1"

  get_clients | jq -e \
    --arg addr "$addr" '
            any(
                .[];
                .address == $addr
                and .floating == true
            )
        ' >/dev/null
}

window_is_pinned() {
  local addr="$1"

  get_clients | jq -e \
    --arg addr "$addr" '
            any(
                .[];
                .address == $addr
                and .pinned == true
            )
        ' >/dev/null
}

get_window_geometry() {
  local addr="$1"

  get_clients | jq -er \
    --arg addr "$addr" '
            .[]
            | select(.address == $addr)
            | "\(.at[0]) \(.at[1]) \(.size[0]) \(.size[1])"
        '
}

# ─────────────────────────────────────────────
# Monitor / workspace
# ─────────────────────────────────────────────

get_monitor_info() {
  hyprctl monitors -j | jq -er '
        .[]
        | select(.focused == true)
        | "\(.x) \(.y) \(.width) \(.height)"
    '
}

get_current_workspace() {
  hyprctl activeworkspace -j | jq -er '.name'
}

calculate_dropdown_position() {
  local info
  info=$(get_monitor_info) || return 1

  local mx my mw mh
  read -r mx my mw mh <<<"$info"

  local width height x y

  width=$((mw * WIDTH_PERCENT / 100))
  height=$((mh * HEIGHT_PERCENT / 100))

  x=$((mx + mw * X_PERCENT / 100))
  y=$((my + mh * Y_PERCENT / 100))

  echo "$x $y $width $height"
}

# ─────────────────────────────────────────────
# Window actions - Lua API
# ─────────────────────────────────────────────

move_window() {
  local addr="$1"
  local x="$2"
  local y="$3"

  lua_dispatch "hl.dispatch(hl.dsp.window.move({
        window = \"address:$addr\",
        x = $x,
        y = $y,
        relative = false
    }))"
}

resize_window() {
  local addr="$1"
  local width="$2"
  local height="$3"

  lua_dispatch "hl.dispatch(hl.dsp.window.resize({
        window = \"address:$addr\",
        x = $width,
        y = $height,
        relative = false
    }))"
}

focus_window() {
  local addr="$1"

  lua_dispatch "hl.dispatch(hl.dsp.focus({
        window = \"address:$addr\"
    }))"
}

move_to_workspace() {
  local addr="$1"
  local workspace="$2"

  local lua_workspace
  lua_workspace=$(lua_escape "$workspace")

  lua_dispatch "hl.dispatch(hl.dsp.window.move({
        window = \"address:$addr\",
        workspace = \"$lua_workspace\",
        follow = false
    }))"
}

ensure_floating() {
  local addr="$1"

  if ! window_is_floating "$addr"; then
    debug_echo "Enabling floating mode"

    lua_dispatch "hl.dispatch(hl.dsp.window.float({
            window = \"address:$addr\",
            action = \"on\"
        }))"
  fi
}

ensure_pinned() {
  local addr="$1"

  if ! window_is_pinned "$addr"; then
    debug_echo "Enabling pin"

    lua_dispatch "hl.dispatch(hl.dsp.window.pin({
            window = \"address:$addr\",
            action = \"on\"
        }))"
  fi
}

ensure_unpinned() {
  local addr="$1"

  if window_is_pinned "$addr"; then
    debug_echo "Disabling pin"

    lua_dispatch "hl.dispatch(hl.dsp.window.pin({
            window = \"address:$addr\",
            action = \"off\"
        }))"
  fi
}

# ─────────────────────────────────────────────
# Animation
# ─────────────────────────────────────────────

animate_slide_down() {
  local addr="$1"
  local target_x="$2"
  local target_y="$3"
  local width="$4"
  local height="$5"

  local start_y=$((target_y - height - 50))
  local step_y=$(((target_y - start_y) / SLIDE_STEPS))

  debug_echo "Sliding down: $addr"

  move_window "$addr" "$target_x" "$start_y"

  sleep 0.05

  for ((i = 1; i <= SLIDE_STEPS; i++)); do
    local current_y=$((start_y + step_y * i))

    move_window "$addr" "$target_x" "$current_y"

    if ((SLIDE_DELAY > 0)); then
      sleep "$(awk -v d="$SLIDE_DELAY" 'BEGIN {print d/1000}')"
    else
      sleep 0.03
    fi
  done

  move_window "$addr" "$target_x" "$target_y"
}

animate_slide_up() {
  local addr="$1"
  local start_x="$2"
  local start_y="$3"
  local width="$4"
  local height="$5"

  local end_y=$((start_y - height - 50))
  local step_y=$(((start_y - end_y) / SLIDE_STEPS))

  debug_echo "Sliding up: $addr"

  for ((i = 1; i <= SLIDE_STEPS; i++)); do
    local current_y=$((start_y - step_y * i))

    move_window "$addr" "$start_x" "$current_y"

    if ((SLIDE_DELAY > 0)); then
      sleep "$(awk -v d="$SLIDE_DELAY" 'BEGIN {print d/1000}')"
    else
      sleep 0.03
    fi
  done
}

# ─────────────────────────────────────────────
# Show terminal
# ─────────────────────────────────────────────

show_terminal() {
  local addr="$1"

  local geometry
  geometry=$(calculate_dropdown_position) ||
    die "Could not calculate dropdown position"

  local x y width height
  read -r x y width height <<<"$geometry"

  local current_ws
  current_ws=$(get_current_workspace) ||
    die "Could not detect current workspace"

  debug_echo "Showing terminal: $addr"
  debug_echo "Workspace: $current_ws"
  debug_echo "Target: $x,$y ${width}x${height}"

  ensure_floating "$addr"

  if terminal_in_special "$addr"; then
    move_to_workspace "$addr" "$current_ws"
  fi

  ensure_pinned "$addr"

  resize_window "$addr" "$width" "$height"

  animate_slide_down \
    "$addr" "$x" "$y" "$width" "$height"

  focus_window "$addr"
}

# ─────────────────────────────────────────────
# Hide terminal
# ─────────────────────────────────────────────

hide_terminal() {
  local addr="$1"

  local geometry
  geometry=$(get_window_geometry "$addr") ||
    die "Could not get terminal geometry"

  local x y width height
  read -r x y width height <<<"$geometry"

  debug_echo "Hiding terminal: $addr"

  animate_slide_up \
    "$addr" "$x" "$y" "$width" "$height"

  ensure_unpinned "$addr"

  move_to_workspace "$addr" "$SPECIAL_WS"

  debug_echo "Terminal returned to scratchpad"
}

# ─────────────────────────────────────────────
# Spawn terminal
# ─────────────────────────────────────────────

spawn_terminal() {
  debug_echo "Creating terminal: $TERMINAL_CMD"

  local geometry
  geometry=$(calculate_dropdown_position) ||
    die "Could not calculate monitor geometry"

  local x y width height
  read -r x y width height <<<"$geometry"

  local before after addr
  before=$(get_clients) ||
    die "Could not read existing windows"

  local lua_command
  lua_command=$(lua_escape "$TERMINAL_CMD")

  hyprctl eval "hl.exec_cmd(\"$lua_command\", {
        float = true,
        size = { $width, $height },
        workspace = \"$SPECIAL_WS silent\"
    })" || die "Hyprland could not execute terminal"

  addr=""

  for _ in {1..50}; do
    sleep 0.1

    after=$(get_clients) || continue

    addr=$(
      jq -r \
        --argjson before "$before" '
                    [
                        .[]
                        | select(
                            ((.class // "") | ascii_downcase) == "foot"
                            or
                            ((.initialClass // "") | ascii_downcase) == "foot"
                        )
                        | . as $client
                        | select(
                            ($before | map(.address) | index($client.address))
                            == null
                        )
                    ]
                    | sort_by(.focusHistoryID)
                    | last
                    | .address // empty
                ' <<<"$after"
    )

    [[ -n "$addr" ]] && break
  done

  [[ -n "$addr" ]] ||
    die "Could not find newly created Foot window"

  printf '%s\n' "$addr" >"$ADDR_FILE"

  debug_echo "New terminal address: $addr"

  ensure_floating "$addr"

  if ! terminal_in_special "$addr"; then
    move_to_workspace "$addr" "$SPECIAL_WS"
  fi

  sleep 0.1

  show_terminal "$addr"
}

# ─────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────

main() {
  local addr

  if addr=$(get_terminal_address); then

    debug_echo "Found terminal: $addr"

    if terminal_in_special "$addr"; then
      debug_echo "Terminal is hidden; showing it"
      show_terminal "$addr"
    else
      debug_echo "Terminal is visible; hiding it"
      hide_terminal "$addr"
    fi

  else
    debug_echo "No existing terminal found"
    spawn_terminal
  fi
}

main
