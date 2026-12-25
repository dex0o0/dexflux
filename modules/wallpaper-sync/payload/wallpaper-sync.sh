#!/usr/bin/env bash
set -Eeuo pipefail

CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
[[ "$CACHE_HOME" == /* ]] || CACHE_HOME="$HOME/.cache"
[[ "$STATE_HOME" == /* ]] || STATE_HOME="$HOME/.local/state"
CACHE_ROOT="$CACHE_HOME/awww"
STATE_DIR="$STATE_HOME/dexflux/wallpaper"
CURRENT_LINK="$STATE_DIR/current"

die() { printf 'dexflux-wallpaper-sync: error: %s\n' "$*" >&2; exit 1; }
info() { printf 'dexflux-wallpaper-sync: %s\n' "$*"; }

usage() {
  cat <<'USAGE'
Sync the active Awww wallpaper into DexFlux state for other tools to consume.

Usage:
  wallpaper-sync.sh [--monitor NAME] [--dry-run] [--wallust]
  wallpaper-sync.sh --check [--monitor NAME]

Options:
  --monitor NAME  Use this monitor instead of the focused Hyprland monitor.
  --dry-run       Resolve the wallpaper and show the planned link without writing.
  --wallust       Also run 'wallust run' for the resolved wallpaper.
  --check         Check dependencies and resolve the current wallpaper only.

The helper reads Awww's cache and writes only:
  $XDG_STATE_HOME/dexflux/wallpaper/current
It does not change Hyprland, Rofi, Waybar, or startup configuration.
USAGE
}

check_dependencies() {
  local command_name
  for command_name in awww hyprctl jq strings rg realpath; do
    command -v "$command_name" >/dev/null 2>&1 ||
      die "required command not found: $command_name"
  done
}

resolve_monitor() {
  if [[ -z "$monitor" ]]; then
    monitor="$(hyprctl monitors -j |
      jq -er '[.[] | select(.focused == true)][0].name')" ||
      die "could not determine the focused Hyprland monitor"
  fi

  [[ -n "$monitor" && "$monitor" != */* && "$monitor" != "." && "$monitor" != ".." ]] ||
    die "invalid monitor name"
}

resolve_wallpaper() {
  local version_dir candidate

  [[ -d "$CACHE_ROOT" ]] ||
    die "Awww cache directory not found: $CACHE_ROOT"

  # Awww stores monitor cache files below a versioned directory. Do not
  # assume a particular version; use the most recently updated matching file.
  for version_dir in "$CACHE_ROOT"/*; do
    [[ -d "$version_dir" && ! -L "$version_dir" ]] || continue
    candidate="$version_dir/$monitor"
    [[ -f "$candidate" && ! -L "$candidate" ]] || continue

    if [[ -z "$cache_file" || "$candidate" -nt "$cache_file" ]]; then
      cache_file="$candidate"
    fi
  done

  [[ -n "$cache_file" ]] ||
    die "no Awww cache entry found for monitor: $monitor"

  wallpaper_path="$(strings -a -- "$cache_file" | rg -m 1 '^/' || true)"
  [[ -n "$wallpaper_path" ]] ||
    die "could not extract a wallpaper path from: $cache_file"

  wallpaper_path="$(realpath -e -- "$wallpaper_path")" ||
    die "cached wallpaper does not exist: $wallpaper_path"
  [[ -f "$wallpaper_path" && -r "$wallpaper_path" ]] ||
    die "cached wallpaper is not a readable regular file: $wallpaper_path"
}

refuse_symlink_components() {
  local path="$1" current="" part
  local -a components=()

  [[ "$path" == /* ]] || die "state directory must be an absolute path: $path"
  case "/$path/" in
    */../*|*/./*) die "state directory contains a dot path component: $path" ;;
  esac

  IFS='/' read -r -a components <<< "$path"
  for part in "${components[@]}"; do
    [[ -n "$part" ]] || continue
    current+="/$part"
    [[ ! -L "$current" ]] || die "refusing symlinked state path: $current"
  done
}

write_current_link() {
  local temporary_link

  refuse_symlink_components "$STATE_DIR"
  [[ ! -e "$STATE_DIR" || -d "$STATE_DIR" ]] ||
    die "state path exists but is not a directory: $STATE_DIR"
  mkdir -p -- "$STATE_DIR"

  [[ ! -e "$CURRENT_LINK" || -L "$CURRENT_LINK" ]] ||
    die "refusing to replace a non-symlink file: $CURRENT_LINK"

  umask 077
  temporary_link="$STATE_DIR/.current.$$.$RANDOM"
  [[ ! -e "$temporary_link" && ! -L "$temporary_link" ]] ||
    die "temporary link already exists: $temporary_link"

  ln -s -- "$wallpaper_path" "$temporary_link"
  if ! mv -Tf -- "$temporary_link" "$CURRENT_LINK"; then
    rm -f -- "$temporary_link"
    die "could not update current wallpaper link"
  fi
}

main() {
  local monitor="" dry_run=0 check_only=0 run_wallust=0

  while [[ "$#" -gt 0 ]]; do
    case "$1" in
      --monitor)
        [[ "$#" -ge 2 && -n "$2" ]] || die "--monitor requires a name"
        monitor="$2"
        shift 2
        ;;
      --dry-run) dry_run=1; shift ;;
      --wallust) run_wallust=1; shift ;;
      --check) check_only=1; shift ;;
      -h|--help) usage; return 0 ;;
      *) usage >&2; die "unknown option: $1" ;;
    esac
  done

  (( dry_run == 0 || check_only == 0 )) ||
    die "--dry-run and --check cannot be used together"

  check_dependencies
  if (( run_wallust )); then
    command -v wallust >/dev/null 2>&1 ||
      die "wallust was requested but is not installed"
  fi

  resolve_monitor
  resolve_wallpaper

  info "monitor: $monitor"
  info "wallpaper: $wallpaper_path"
  info "cache entry: $cache_file"

  if (( check_only )); then
    info "checks passed; no files changed"
    return 0
  fi

  if (( dry_run )); then
    info "would update: $CURRENT_LINK"
    (( run_wallust == 0 )) || info "would run: wallust run <wallpaper> -s"
    info "dry-run complete; no files changed"
    return 0
  fi

  (( EUID != 0 )) || die "refusing to run as root"
  write_current_link
  info "updated: $CURRENT_LINK"

  if (( run_wallust )); then
    wallust run "$wallpaper_path" -s
  fi
}

cache_file=""
wallpaper_path=""
monitor=""
main "$@"
