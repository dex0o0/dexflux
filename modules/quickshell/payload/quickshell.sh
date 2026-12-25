#!/usr/bin/env bash
set -euo pipefail

MODULE_ROOT="$(cd -- "$(dirname -- "$0")" && pwd -P)"
SOURCE_DIR="$MODULE_ROOT/quickshell"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"
QUICKSHELL_HOME="$CONFIG_HOME/quickshell"
LINK_PATH="$QUICKSHELL_HOME/dexflux"
USER_CONFIG_HOME="$CONFIG_HOME/dexflux/quickshell"
USER_CONFIG_FILE="$USER_CONFIG_HOME/config.json"
CONFIG_TEMPLATE="$SOURCE_DIR/config.json"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
[[ "$DATA_HOME" == /* ]] || DATA_HOME="$HOME/.local/share"
WALLPAPER_PALETTE_SCRIPT="$DATA_HOME/dexflux/modules/wallpaper-sync/wallpaper-palette.py"
WALLPAPER_SWITCH_SCRIPT="$CONFIG_HOME/hypr/UserScripts/WallpaperSelect.sh"

info() { printf 'dexflux-quickshell: %s\n' "$*"; }
warn() { printf 'dexflux-quickshell: warning: %s\n' "$*" >&2; }
die() { printf 'dexflux-quickshell: error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'USAGE'
Manage the optional DexFlux Quickshell configuration link.
Usage:
  quickshell.sh link [--dry-run]
  quickshell.sh unlink [--dry-run]
  quickshell.sh status
  quickshell.sh doctor
  quickshell.sh launch
  quickshell.sh ipc TARGET METHOD [ARGUMENTS...]
USAGE
}

prepare_user_config() {
  local dry_run="$1"
  [[ -f "$CONFIG_TEMPLATE" && ! -L "$CONFIG_TEMPLATE" ]] ||
    die "default configuration template is missing: $CONFIG_TEMPLATE"
  if [[ -e "$USER_CONFIG_FILE" || -L "$USER_CONFIG_FILE" ]]; then
    [[ -f "$USER_CONFIG_FILE" && ! -L "$USER_CONFIG_FILE" ]] ||
      die "user configuration path exists but is not a regular file: $USER_CONFIG_FILE"
    info "preserving existing user configuration"
    return 0
  fi
  if [[ "$dry_run" == 1 ]]; then
    info "would copy starter config to $USER_CONFIG_FILE"
    return 0
  fi
  mkdir -p -- "$USER_CONFIG_HOME"
  if ! (set -o noclobber; cat -- "$CONFIG_TEMPLATE" > "$USER_CONFIG_FILE") 2>/dev/null; then
    [[ -f "$USER_CONFIG_FILE" && ! -L "$USER_CONFIG_FILE" ]] ||
      die "could not create user configuration: $USER_CONFIG_FILE"
    info "user configuration appeared during setup; preserving it"
    return 0
  fi
  info "created user configuration: $USER_CONFIG_FILE"
}

link_config() {
  local dry_run="$1" source_real config_real linked_real
  [[ -d "$SOURCE_DIR" && ! -L "$SOURCE_DIR" && -f "$SOURCE_DIR/shell.qml" ]] ||
    die "Quickshell payload is missing; install the quickshell module first"
  [[ "$EUID" -ne 0 ]] || die "refusing to manage user config as root"
  source_real="$(realpath -e -- "$SOURCE_DIR")"

  if [[ -L "$LINK_PATH" ]]; then
    linked_real="$(realpath -e -- "$LINK_PATH" 2>/dev/null || true)"
    [[ "$linked_real" == "$source_real" ]] ||
      die "refusing to replace unrelated symlink: $LINK_PATH"
    prepare_user_config "$dry_run"
    info "configuration link already points to this module"
    return 0
  fi
  [[ ! -e "$LINK_PATH" ]] ||
    die "configuration path already exists; refusing to replace it: $LINK_PATH"

  if [[ "$dry_run" == 1 ]]; then
    info "would create $LINK_PATH -> $source_real"
    prepare_user_config 1
    return 0
  fi
  mkdir -p -- "$QUICKSHELL_HOME"
  config_real="$(realpath -e -- "$QUICKSHELL_HOME")"
  [[ "$LINK_PATH" == "$config_real/dexflux" ]] ||
    die "unexpected Quickshell config path resolution"
  prepare_user_config 0
  ln -s -- "$source_real" "$LINK_PATH"
  info "linked $LINK_PATH -> $source_real"
}

unlink_config() {
  local dry_run="$1" source_real linked_real
  if [[ ! -L "$LINK_PATH" ]]; then
    [[ ! -e "$LINK_PATH" ]] || die "refusing to remove non-symlink path: $LINK_PATH"
    info "no DexFlux configuration link exists"
    return 0
  fi
  source_real="$(realpath -e -- "$SOURCE_DIR")" || die "module payload is not installed"
  linked_real="$(realpath -e -- "$LINK_PATH" 2>/dev/null || true)"
  [[ "$linked_real" == "$source_real" ]] ||
    die "refusing to remove symlink not owned by this module"
  if [[ "$dry_run" == 1 ]]; then
    info "would remove $LINK_PATH"
    return 0
  fi
  rm -- "$LINK_PATH"
  info "removed the DexFlux configuration symlink"
}

status() {
  if [[ -L "$LINK_PATH" ]]; then
    info "configuration link: $(readlink -- "$LINK_PATH")"
  elif [[ -e "$LINK_PATH" ]]; then
    info "configuration path exists but is not a symlink"
  else
    info "configuration is not linked"
  fi
}

validate_link() {
  [[ -L "$LINK_PATH" ]] || die "configuration is not linked; run link first"
  [[ -d "$SOURCE_DIR" && ! -L "$SOURCE_DIR" && -f "$SOURCE_DIR/shell.qml" ]] ||
    die "Quickshell payload is missing; install the quickshell module first"
  local source_real linked_real
  source_real="$(realpath -e -- "$SOURCE_DIR")"
  linked_real="$(realpath -e -- "$LINK_PATH" 2>/dev/null || true)"
  [[ "$linked_real" == "$source_real" ]] || die "configuration link points elsewhere"
}

qml_graphical_effects_available() {
  local root qtpaths_output
  local -a roots=()
  local -a env_roots=()

  for root in "${QML_IMPORT_PATH:-}" "${QML2_IMPORT_PATH:-}"; do
    [[ -n "$root" ]] || continue
    IFS=: read -r -a env_roots <<<"$root"
    roots+=("${env_roots[@]}")
  done

  for root in qtpaths6 qtpaths; do
    if command -v "$root" >/dev/null 2>&1; then
      qtpaths_output="$("$root" --query QT_INSTALL_QML 2>/dev/null || true)"
      [[ -n "$qtpaths_output" ]] && roots+=("$qtpaths_output")
    fi
  done

  roots+=(
    /usr/lib/qt6/qml
    /usr/lib64/qt6/qml
    /usr/lib/x86_64-linux-gnu/qt6/qml
    /usr/lib/aarch64-linux-gnu/qt6/qml
    /usr/local/lib/qt6/qml
  )

  for root in "${roots[@]}"; do
    [[ -n "$root" && -f "$root/Qt5Compat/GraphicalEffects/qmldir" ]] && return 0
  done
  return 1
}

report_optional_feature() {
  local feature="$1" command_name
  shift
  local -a missing=()
  for command_name in "$@"; do
    command -v "$command_name" >/dev/null 2>&1 || missing+=("$command_name")
  done
  if (("${#missing[@]}" == 0)); then
    info "[ok] optional feature: $feature"
  else
    warn "[missing] optional feature: $feature (missing: ${missing[*]})"
  fi
}

doctor() {
  local command_name required_missing=0 config_file terminal shell_name
  for command_name in qs hyprctl jq cava; do
    if command -v "$command_name" >/dev/null 2>&1; then
      info "[ok] required command: $command_name"
    else
      warn "[missing] required command: $command_name"
      required_missing=1
    fi
  done

  if qml_graphical_effects_available; then
    info "[ok] required QML import: Qt5Compat.GraphicalEffects"
  else
    warn "[missing] required QML import: Qt5Compat.GraphicalEffects (Arch package: qt6-5compat)"
    required_missing=1
  fi

  report_optional_feature "clipboard history and paste" cliphist wl-paste wl-copy
  report_optional_feature "calculator" qalc

  if [[ -f "$WALLPAPER_PALETTE_SCRIPT" ]]; then
    report_optional_feature "per-monitor wallpaper colors" python3 wallust
  else
    warn "[missing] optional feature: per-monitor wallpaper colors (install the wallpaper-sync module)"
  fi

  report_optional_feature "package file lookup" pacman

  config_file="$CONFIG_TEMPLATE"
  if [[ -f "$USER_CONFIG_FILE" && ! -L "$USER_CONFIG_FILE" ]]; then
    config_file="$USER_CONFIG_FILE"
  fi
  terminal=foot
  shell_name=zsh
  if command -v jq >/dev/null 2>&1 && [[ -f "$config_file" ]]; then
    terminal="$(jq -r '.apps.terminal // "foot"' "$config_file" 2>/dev/null || printf foot)"
    shell_name="$(jq -r '.apps.shell // "zsh"' "$config_file" 2>/dev/null || printf zsh)"
  fi
  report_optional_feature "configured terminal and shell" "$terminal" "$shell_name"
  report_optional_feature "desktop notifications" notify-send

  if [[ -f "$WALLPAPER_SWITCH_SCRIPT" ]]; then
    info "[ok] optional feature: wallpaper search actions"
  else
    warn "[missing] optional feature: wallpaper search actions ($WALLPAPER_SWITCH_SCRIPT)"
  fi

  info "emoji search uses a built-in catalog and has no external dependency"
  info "doctor does not install or modify packages"
  ((required_missing == 0))
}

launch() {
  command -v qs >/dev/null 2>&1 || die "Quickshell executable 'qs' was not found"
  validate_link
  exec qs --path "$LINK_PATH"
}

ipc_call() {
  command -v qs >/dev/null 2>&1 || die "Quickshell executable 'qs' was not found"
  (($# >= 2)) || die "usage: quickshell.sh ipc TARGET METHOD [ARGUMENTS...]"
  validate_link
  exec qs --path "$LINK_PATH" ipc call "$@"
}

action="${1:-help}"
[[ "$#" -eq 0 ]] || shift
case "$action" in
  help|-h|--help) usage ;;
  link|unlink)
    dry_run=0
    while [[ "$#" -gt 0 ]]; do
      case "$1" in
        --dry-run) dry_run=1; shift ;;
        *) die "unknown option: $1" ;;
      esac
    done
    if [[ "$action" == link ]]; then link_config "$dry_run"; else unlink_config "$dry_run"; fi
    ;;
  status) [[ "$#" -eq 0 ]] || die "usage: quickshell.sh status"; status ;;
  doctor) [[ "$#" -eq 0 ]] || die "usage: quickshell.sh doctor"; doctor ;;
  launch) [[ "$#" -eq 0 ]] || die "usage: quickshell.sh launch"; launch ;;
  ipc) ipc_call "$@" ;;
  *) usage >&2; die "unknown command: $action" ;;
esac
