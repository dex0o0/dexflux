#!/usr/bin/env bash
# Adapted from the policy-aware HyprFlux v2.0.0 sleep-action helper.
# Upstream: https://github.com/ahmad9059/HyprFlux
# Copyright (c) 2024 ahmad9059; see LICENSE and NOTICE.md in the repository.
#
# Usage: SleepAction.sh suspend|hibernate|sleep [--check]
# This helper never writes sysfs, edits boot settings, or forces a power action.

set -u

action="\${1:-}"
check="\${2:-}"
case "$action" in suspend|hibernate|sleep) ;; *) exit 2 ;; esac
case "$check" in ""|--check) ;; *) exit 2 ;; esac

notify_failure() {
  local title="$1" message="$2"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -u critical -i dialog-warning "$title" "$message" || true
  else
    printf 'dexflux: %s: %s\n' "$title" "$message" >&2
  fi
}

logind_allows() {
  local method="$1" response type value
  response="$(busctl --system call org.freedesktop.login1 \
    /org/freedesktop/login1 org.freedesktop.login1.Manager "$method" 2>/dev/null)" || return 1

  read -r type value <<< "$response"
  [[ "$type" == s && -n "$value" ]] || return 1
  value="\${value%\"}"
  value="\${value#\"}"
  [[ "$value" == yes || "$value" == challenge ]]
}

has_resume_parameter() {
  local cmdline_file token found=0
  local -a parameters=()
  cmdline_file="\${DEXFLUX_CMDLINE_FILE:-/proc/cmdline}"
  [[ -r "$cmdline_file" ]] || return 1

  read -r -a parameters < "$cmdline_file" || true
  for token in "\${parameters[@]}"; do
    case "$token" in
      noresume) return 1 ;;
      resume=*) [[ -n "\${token#resume=}" ]] && found=1 ;;
    esac
  done
  [[ "$found" == 1 ]]
}

available() {
  case "$1" in
    suspend) logind_allows CanSuspend ;;
    hibernate) has_resume_parameter && logind_allows CanHibernate ;;
    *) return 1 ;;
  esac
}

if [[ "$action" == sleep ]]; then
  if available suspend; then
    action=suspend
  elif available hibernate; then
    action=hibernate
  else
    [[ "$check" == --check ]] && exit 1
    notify_failure "Sleep action unavailable" \
      "Neither Suspend nor configured Hibernate is permitted. No power action was started."
    exit 1
  fi
elif ! available "$action"; then
  [[ "$check" == --check ]] && exit 1
  notify_failure "Sleep action unavailable" \
    "$action is disabled by system policy or lacks a resume= kernel parameter. No power action was started."
  exit 1
fi

[[ "$check" == --check ]] && exit 0
exec systemctl "$action"
