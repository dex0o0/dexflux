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
- `install --all [--dry-run]` — preflight and install every repository module
  in deterministic name order. All manifests and command requirements are
  checked before the first change. A real batch holds one installer lock and
  creates one independently restorable backup per module. If a later module
  fails during activation, earlier successful modules remain installed and
  their backups are retained; restore those backups individually if needed.
  Dry-run validates the complete batch and lists the planned payloads without
  creating module directories or backups.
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
contains:

- `name`, `source_valid`, and `requirements_ok`.
- `installed` — whether a non-symlink module directory exists in
  DexFlux's managed module root. It does not mean that the package is healthy.
- `integrity` — the existing integrity value: `not-installed`, `clean`,
  `modified`, `untracked`, `invalid-state`, or `unsafe-path`.
- `managed_status` — `managed` when the installed directory matches its
  recorded SHA-256 state; otherwise one of `not-installed`, `modified`,
  `untracked`, `invalid-state`, or `unsafe-path`.
- `integration_status` — `linked`, `external`, or `not-detected`.
  `linked` is currently reserved for the Quickshell named-config symlink
  when it resolves to the expected DexFlux-managed payload. `external`
  means one or more recognized integration artifacts exist outside the
  managed module directory.
- `integration_paths` — the paths that caused an `external` or `linked`
  result; an empty array means no supported artifact was detected.

Integration detection is deliberately narrow and read-only. It checks
Hyprland entrypoint files, selected HyprTools binaries in `~/.local/bin`,
the conventional Hyprland scripts directories, the Quickshell
`quickshell/dexflux` path, the Rofi reminder theme and selected Rofi config
files, `SleepAction.sh` in its documented user locations, the Wallpaper Sync
state symlink, and Waybar config files containing `waybar-updates.py` or
`custom/dexflux-updates`. These are evidence of related files or links, not
proof that the complete module is installed, active, or behaving correctly.
Unknown layouts and custom paths may remain `not-detected`.

The human-readable table calls the DexFlux package column `MANAGED` and
shows the separate `INTEGRATION` status. Detected paths are printed beneath
their module. These informational statuses do not change `doctor.ok`;
required source, dependency, and managed-install integrity checks retain
their existing exit-code behavior.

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
