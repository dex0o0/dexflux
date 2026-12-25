# DexFlux CLI contract — v1

The CLI is `install.sh`, with `scripts/dexflux` as its implementation.
It is intended to remain usable without Hyprland, Rofi, Quickshell, or a
graphical session.

## Commands

- `list` — list repository modules.
- `check MODULE` — validate the module manifest and payload, then check
  executable requirements.
- `doctor` — perform read-only checks of core commands, XDG paths, user
  configuration, repository manifests, module requirements, and installed
  module integrity.
- `install --module MODULE [--dry-run]` — install one selected module.
- `uninstall --module MODULE [--force] [--dry-run]` — move an installed
  module into a recoverable backup. Modified or untracked installations
  require explicit `--force`.
- `restore [BACKUP_ID|latest] [--force] [--dry-run]` — restore a previous
  module state.

The installer refuses to run mutation commands as root.

## Exit codes

- `0` — command completed successfully; for `doctor`, all reported
  required checks passed.
- `1` — an operation or validation failed, or `doctor` found an unhealthy
  required condition.
- `2` — invalid command syntax or an unsupported option.

## Machine-readable output

`list --json`, `check MODULE --json`, and `doctor --json` emit one JSON
document on standard output. Human-readable progress and warning messages are
written to standard error when JSON mode is active.

Every JSON document contains `schema_version: 1`. The list response has a
`modules` array. The check response has `ok`, `action`, and `module`
fields. The doctor response has `ok`, `checks`, and `modules` fields.

The doctor check records contain a check `name`, boolean `ok`, and
supporting `path` or `detail` fields when applicable. Each module record
contains `name`, `source_valid`, `requirements_ok`, `installed`, and
`integrity`. The `integrity` state is one of `not-installed`, `clean`,
`modified`, `untracked`, `invalid-state`, or `unsafe-path`.

Consumers should reject unknown schema versions and ignore fields they do
not use. The JSON schema may be extended additively within v1; breaking
renames or semantic changes require a new schema version.

## User configuration

Optional settings live at
`$XDG_CONFIG_HOME/dexflux/config` (default: `~/.config/dexflux/config`).
The current supported setting is:

```ini
color=auto
```

Accepted values are `auto`, `always`, and `never`. Unknown keys,
malformed records, unsupported values, and symlinked config paths are
reported by `doctor`. The configuration is never created or rewritten by
the installer.
