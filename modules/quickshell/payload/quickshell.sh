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

info() { printf 'dexflux-quickshell: %s\n' "$*"; }
die() { printf 'dexflux-quickshell: error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'USAGE'
Manage the optional DexFlux Quickshell configuration link.
Usage:
  quickshell.sh link [--dry-run]
  quickshell.sh unlink [--dry-run]
  quickshell.sh status
  quickshell.sh launch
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

launch() {
  command -v qs >/dev/null 2>&1 || die "Quickshell executable 'qs' was not found"
  [[ -L "$LINK_PATH" ]] || die "configuration is not linked; run link first"
  local source_real linked_real
  source_real="$(realpath -e -- "$SOURCE_DIR")"
  linked_real="$(realpath -e -- "$LINK_PATH" 2>/dev/null || true)"
  [[ "$linked_real" == "$source_real" ]] || die "configuration link points elsewhere"
  exec qs --path "$LINK_PATH"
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
  launch) [[ "$#" -eq 0 ]] || die "usage: quickshell.sh launch"; launch ;;
  *) usage >&2; die "unknown command: $action" ;;
esac
