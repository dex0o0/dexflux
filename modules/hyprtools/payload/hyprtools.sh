#!/usr/bin/env bash
set -Eeuo pipefail

REPOSITORY="https://github.com/dex0o0/hyprtools.git"
PINNED_COMMIT="a3d7ce1d2119b6e0cb4d4ebe4d26e04e370ed939"
BINARIES=(rofi-search brightness-control remind remind-daemon)
THEMES=(config-search.rasi config-brightness.rasi remind.rasi)

CACHE_BASE="${XDG_CACHE_HOME:-$HOME/.cache}"
CONFIG_BASE="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_BASE="${XDG_STATE_HOME:-$HOME/.local/state}"
[[ "$CACHE_BASE" == /* ]] || CACHE_BASE="$HOME/.cache"
[[ "$CONFIG_BASE" == /* ]] || CONFIG_BASE="$HOME/.config"
[[ "$STATE_BASE" == /* ]] || STATE_BASE="$HOME/.local/state"
CACHE_HOME="$CACHE_BASE/dexflux"
SOURCE_DIR="${DEXFLUX_HYPRTOOLS_SOURCE:-$CACHE_HOME/hyprtools-source}"
BUILD_DIR="$CACHE_HOME/hyprtools-target"
BIN_DIR="$HOME/.local/bin"
ROFI_DIR="$CONFIG_BASE/rofi"
SERVICE_DIR="$CONFIG_BASE/systemd/user"
BACKUP_ROOT="$STATE_BASE/dexflux/hyprtools-backups"

die() { printf 'dexflux-hyprtools: error: %s\n' "$*" >&2; exit 1; }
info() { printf 'dexflux-hyprtools: %s\n' "$*"; }
warn() { printf 'dexflux-hyprtools: warning: %s\n' "$*" >&2; }

refuse_symlink_paths() {
  local candidate
  for candidate in \
    "$HOME/.local" "$HOME/.local/bin" "$HOME/.local/state" \
    "$HOME/.local/state/dexflux" "$HOME/.cache" "$HOME/.config" \
    "${XDG_CACHE_HOME:-$HOME/.cache}" "${XDG_CONFIG_HOME:-$HOME/.config}" \
    "${XDG_STATE_HOME:-$HOME/.local/state}" "$BIN_DIR" "$CACHE_HOME" \
    "$SOURCE_DIR" "$BUILD_DIR" "$BACKUP_ROOT" "$ROFI_DIR" "$SERVICE_DIR"; do
    [[ ! -L "$candidate" ]] || die "refusing symlinked path: $candidate"
  done
}

usage() {
  cat <<'USAGE'
Build and install the pinned HyprTools source without replacing desktop configs.

Usage:
  hyprtools.sh --check
  hyprtools.sh build [--dry-run]
  hyprtools.sh install [--dry-run] [--force] [--enable-service]
  hyprtools.sh service-enable

Options:
  --dry-run         Show planned work without cloning, building, or writing files.
  --force           Back up and replace existing binaries in ~/.local/bin.
  --enable-service  Enable remind.service explicitly after installing binaries.

The source is pinned to a reviewed HyprTools commit. Existing Rofi themes and
systemd user services are never overwritten.
USAGE
}

check_commands() {
  local command_name
  for command_name in git cargo; do
    command -v "$command_name" >/dev/null 2>&1 ||
      die "required command not found: $command_name"
  done
}

verify_source() {
  local actual remote
  [[ -d "$SOURCE_DIR/.git" ]] || die "source checkout missing: $SOURCE_DIR"
  remote="$(git -C "$SOURCE_DIR" remote get-url origin)"
  [[ "$remote" == "$REPOSITORY" ]] || die "unexpected HyprTools origin: $remote"
  actual="$(git -C "$SOURCE_DIR" rev-parse HEAD)"
  [[ "$actual" == "$PINNED_COMMIT" ]] ||
    die "source revision mismatch: expected $PINNED_COMMIT, got $actual"
  [[ -z "$(git -C "$SOURCE_DIR" status --porcelain)" ]] ||
    die "source checkout has local modifications; use a clean pinned checkout"
}

prepare_source() {
  if [[ -n "${DEXFLUX_HYPRTOOLS_SOURCE:-}" ]]; then
    SOURCE_DIR="$(realpath -e -- "$DEXFLUX_HYPRTOOLS_SOURCE")" ||
      die "local HyprTools source directory does not exist"
    verify_source
    return
  fi

  refuse_symlink_paths
  mkdir -p -- "$CACHE_HOME"

  if [[ ! -d "$SOURCE_DIR/.git" ]]; then
    [[ ! -e "$SOURCE_DIR" ]] || die "source cache exists but is not a Git checkout"
    git clone --filter=blob:none --no-checkout "$REPOSITORY" "$SOURCE_DIR"
  fi

  local actual
  actual="$(git -C "$SOURCE_DIR" rev-parse HEAD 2>/dev/null || true)"
  if [[ "$actual" != "$PINNED_COMMIT" ]]; then
    git -C "$SOURCE_DIR" fetch --depth 1 origin "$PINNED_COMMIT"
  fi
  git -C "$SOURCE_DIR" checkout --detach "$PINNED_COMMIT"
  verify_source
}

build_tools() {
  prepare_source
  mkdir -p -- "$BUILD_DIR"
  info "building HyprTools at $PINNED_COMMIT"
  CARGO_TARGET_DIR="$BUILD_DIR" cargo build \
    --release --workspace --manifest-path "$SOURCE_DIR/Cargo.toml"

  local binary
  for binary in "${BINARIES[@]}"; do
    [[ -x "$BUILD_DIR/release/$binary" ]] ||
      die "expected build output is missing: $binary"
  done
}

install_binaries() {
  local force="$1" binary source destination backup_dir
  refuse_symlink_paths
  mkdir -p -- "$BIN_DIR"

  backup_dir=""
  for binary in "${BINARIES[@]}"; do
    source="$BUILD_DIR/release/$binary"
    destination="$BIN_DIR/$binary"
    [[ -x "$source" ]] || die "built binary missing: $source"
    [[ ! -L "$destination" ]] || die "refusing to replace symlink: $destination"

    if [[ -e "$destination" && "$force" != 1 ]]; then
      info "already exists; left untouched: $destination"
      continue
    fi

    if [[ -e "$destination" ]]; then
      [[ -f "$destination" ]] || die "destination is not a regular file: $destination"
      if [[ -z "$backup_dir" ]]; then
        mkdir -p -- "$BACKUP_ROOT"
        [[ ! -L "$BACKUP_ROOT" ]] || die "refusing symlinked backup directory"
        backup_dir="$(mktemp -d "$BACKUP_ROOT/$(date +%Y%m%d-%H%M%S)-XXXXXX")"
      fi
      cp -a -- "$destination" "$backup_dir/$binary"
    fi

    local staged="$BIN_DIR/.$binary.dexflux.$$"
    install -m 0755 -- "$source" "$staged"
    mv -f -- "$staged" "$destination"
    info "installed: $destination"
  done

  [[ -z "$backup_dir" ]] || info "previous binaries backed up at: $backup_dir"
}

install_themes() {
  local theme source destination
  refuse_symlink_paths
  mkdir -p -- "$ROFI_DIR"
  for theme in "${THEMES[@]}"; do
    if [[ "$theme" == "remind.rasi" ]]; then
      source="$SOURCE_DIR/crates/remind/assets/remind.rasi"
    else
      source="$SOURCE_DIR/rofi-themes/$theme"
    fi
    destination="$ROFI_DIR/$theme"
    [[ -f "$source" ]] || die "theme missing from source: $theme"
    if [[ -e "$destination" || -L "$destination" ]]; then
      info "theme already exists; left untouched: $destination"
    else
      install -m 0644 -- "$source" "$destination"
      info "installed theme: $destination"
    fi
  done
}

enable_remind_service() {
  local source destination
  command -v systemctl >/dev/null 2>&1 || die "systemctl not found"
  source="$SOURCE_DIR/packaging/remind.service"
  destination="$SERVICE_DIR/remind.service"
  [[ -f "$source" ]] || die "remind.service missing from HyprTools source"
  refuse_symlink_paths
  mkdir -p -- "$SERVICE_DIR"

  if [[ -e "$destination" || -L "$destination" ]]; then
    die "service file already exists; refusing to overwrite: $destination"
  fi

  install -m 0644 -- "$source" "$destination"
  systemctl --user daemon-reload
  systemctl --user enable --now remind.service
  info "enabled remind.service for this user"
}

main() {
  local action="${1:-help}" dry_run=0 force=0 enable_service=0
  shift 2>/dev/null || true

  while [[ "$#" -gt 0 ]]; do
    case "$1" in
      --dry-run) dry_run=1; shift ;;
      --force) force=1; shift ;;
      --enable-service) enable_service=1; shift ;;
      -h|--help) usage; return 0 ;;
      *) die "unknown option: $1" ;;
    esac
  done

  case "$action" in
    help|-h|--help) usage ;;
    --check)
      check_commands
      info "build dependencies are available"
      ;;
    build|install)
      (( EUID != 0 )) || die "refusing to run as root"
      check_commands
      if (( dry_run )); then
        info "would fetch $REPOSITORY at $PINNED_COMMIT"
        info "would build the four workspace binaries into $BUILD_DIR"
        [[ "$action" != install ]] || info "would install selected outputs into $BIN_DIR"
        [[ "$enable_service" != 1 ]] || info "would enable remind.service after installation"
        return 0
      fi
      build_tools
      if [[ "$action" == install ]]; then
        install_binaries "$force"
        install_themes
        if (( enable_service )); then
          enable_remind_service
        fi
      fi
      ;;
    service-enable)
      (( EUID != 0 )) || die "refusing to run as root"
      verify_source
      enable_remind_service
      ;;
    *)
      usage >&2
      die "unknown action: $action"
      ;;
  esac
}

main "$@"
