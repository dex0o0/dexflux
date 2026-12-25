# DexFlux — Roadmap & TODO

> Last updated: 2026-12-25  
> Project direction: **CLI-first**, modular, user-local tools for an existing Arch Linux + Hyprland desktop.

This file is the development roadmap and source of truth for planned work. Each implementation should be delivered in a focused branch and pull request. Do not merge a PR or apply changes to a user's desktop configuration without explicit approval.

## Project vision

Build DexFlux as a dependable, modular control layer for a Hyprland desktop. It should connect existing tools instead of replacing them, expose consistent commands, and make useful workflows easier to inspect, automate, and reverse.

DexFlux is an enhancement layer, not a distribution installer or a replacement for the user's dotfiles.

### Product and architecture decisions

- [x] **CLI-first:** the command-line interface is the primary interface.
- [x] **Composable integrations:** Rofi, Waybar, Quickshell, and systemd user services can call DexFlux commands or consume documented output.
- [ ] A standalone graphical control center is out of scope for the initial releases. Reconsider only after the CLI and module interfaces are stable.
- [x] Keep modules independently installable and removable; support an explicit `install --all` batch without removing individual-module workflows.
- [x] Prefer user-level operation. The core installer refuses root; any unavoidable privileged operation must be isolated, explained, and explicitly authorized.
- [x] Never silently rewrite existing Hyprland, Waybar, Rofi, Quickshell, firewall, network, power, or startup configuration.

## Current repository status

**Snapshot:** 2026-12-25, after PR [#20](https://github.com/dex0o0/dexflux/pull/20)
was merged into `master`.

- [x] PRs **#1–#20 are merged** into `master`; the milestones below describe
  the currently merged implementation baseline.
- [x] The repository contains **9 opt-in modules**: `hyprland-config`,
  `hyprtools`, `personal-scripts`, `quickshell`, `remind-rofi`,
  `rofi-config`, `sleep-manager`, `wallpaper-sync`, and
  `waybar-updates`.
- [x] **Installer foundation and hardening:** explicit manifest allowlists,
  path/mode validation, backup metadata checks, safe restore, rollback,
  failure-injection tests, and SHA-256 managed-install tracking (PRs
  [#1](https://github.com/dex0o0/dexflux/pull/1),
  [#3](https://github.com/dex0o0/dexflux/pull/3),
  [#6](https://github.com/dex0o0/dexflux/pull/6), and
  [#13](https://github.com/dex0o0/dexflux/pull/13)).
- [x] **Batch installation:** `install --all [--dry-run]` preflights every
  module, holds one installer lock for a real batch, and creates one
  independently restorable backup per module (PR
  [#20](https://github.com/dex0o0/dexflux/pull/20)).
- [x] **Wallpaper Provider:** read-only, versioned Awww JSON API with
  per-monitor metadata, wallpaper paths, monitor filtering, and strict
  validation (PR [#16](https://github.com/dex0o0/dexflux/pull/16)).
- [x] **Per-monitor Quickshell palettes:** independent Wallust palette/cache
  per active monitor, isolated from the user's global Wallust configuration,
  with live refresh and fallback colors (PR
  [#17](https://github.com/dex0o0/dexflux/pull/17)).
- [x] **Quickshell runtime integration:** named-config path resolution and
  startup (PR [#18](https://github.com/dex0o0/dexflux/pull/18)), plus
  scoped IPC, dependency diagnostics, and guarded shortcuts in the bundled
  Hyprland Lua config (PR
  [#19](https://github.com/dex0o0/dexflux/pull/19)).
- [x] **Doctor integration detection:** distinguish DexFlux-managed modules
  from recognized external desktop artifacts (PRs
  [#14](https://github.com/dex0o0/dexflux/pull/14) and
  [#15](https://github.com/dex0o0/dexflux/pull/15)).
- [x] **Personal integrations and UI modules:** migrated Hyprland/scripts,
  Quickshell, and Rofi collections plus supporting sleep, Waybar, Remind,
  and HyprTools modules (PRs #5 and #8–#11).
- [x] PR #20 CI passed all three jobs (Ubuntu integration tests, clean Arch
  tests, and quality checks) in
  [CI run #51783299516](https://github.com/dex0o0/dexflux/actions/runs/51783299516).
- [x] The maintainer tested `./install.sh install --all` on the maintained
  Arch/Hyprland desktop; the complete installation worked and no problems
  had been observed at the time of this update.
- [ ] Complete and record the real Rofi `-dump-theme` parser/visual review;
  headless CI may skip that check when Rofi is unavailable.

The project is an add-on layer for an already working Arch Linux + Hyprland
system. Packaging a configuration does not activate it or replace the user's
live setup.

---

## Phase 1 — Core Foundation

**Goal:** make installation, configuration, diagnostics, and rollback dependable before expanding the feature set.

### Installer and module system

- [x] Treat each module manifest as an explicit allowlist; install only declared files.
- [x] Reject malformed and duplicate entries, traversal paths, symlinked payload paths, and special permission bits.
- [x] Validate backup metadata and protect user-modified installed files during restore.
- [x] Add failure-injection tests for staging, backup creation, module activation, metadata writes, and restore rollback (PR [#6](https://github.com/dex0o0/dexflux/pull/6)).
- [x] Add regression coverage for malformed entries, traversal, symlinked paths, special modes, and restore rollback.
- [x] Review race/symlink boundaries and document the threat model, including the explicit same-user TOCTOU limitation (`docs/installer-threat-model.md`).
- [x] Define Manifest v1 and test comments, nested paths, spaces, optional module metadata, malformed rows, traversal, and symlinked parents (`docs/module-manifest.md`).
- [x] Add backup-based uninstall with SHA-256 modification detection, explicit `--force`, and restore support.
- [x] Add `install --all [--dry-run]` with complete preflight, deterministic module order, one batch lock, per-module backups, and clear partial-failure recovery boundaries (PR [#20](https://github.com/dex0o0/dexflux/pull/20)).
- [x] Test batch dry-run, all-module installation, backup creation, and invalid option combinations in CI.

### XDG and configuration

- [x] Respect absolute `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, and `XDG_CACHE_HOME` values in the core CLI; relative values fall back to standard per-user defaults.
- [x] Audit first-party module helpers and normalize relative XDG values in Quickshell, Wallpaper Sync, HyprTools, Remind Rofi, and Waybar. The compatibility `personal-scripts` and `hyprland-config` payloads intentionally retain upstream/user-specific paths; `~/.local/bin` remains the conventional executable destination because the XDG Base Directory spec has no bin directory variable.
- [x] Add a documented `$XDG_CONFIG_HOME/dexflux/config` file with validation and a safe default (`docs/config.example`).

### Diagnostics and CLI

- [x] Implement read-only `doctor` for core command availability, XDG path safety, user configuration, source manifests/payloads, module requirements, installed-module integrity, and narrowly defined external desktop integration detection. Detection reports evidence paths and never mutates configurations (PRs [#13](https://github.com/dex0o0/dexflux/pull/13), [#14](https://github.com/dex0o0/dexflux/pull/14), and [#15](https://github.com/dex0o0/dexflux/pull/15)).
- [x] Standardize core CLI help, syntax/operational exit codes, error messages, and progress/warning streams.
- [x] Provide versioned JSON output (`schema_version: 1`) for `list`, `check`, and `doctor`; document the consumer contract in `docs/cli-contract.md`.
- [x] Provide `--dry-run` for core install, uninstall, and restore mutations; `check` remains read-only.

### Quality gates

- [x] Expand unit and integration tests for custom/relative XDG paths, read-only JSON diagnostics, Manifest v1 nested/spaced paths, modified-module uninstall, backup restore, and Waybar path resolution.
- [x] Add ShellCheck, `shfmt`, Ruff lint/format, and mypy quality gates to CI.
- [x] Close the `DEXFLUX_EMOJI_DATA` here-document in `RofiEmoji.sh`; the repository-wide `bash -n` pass now checks this file too.
- [x] Pass the clean Arch Linux CI job and the Ubuntu integration job; all quality gates also pass in [CI run #51767234527](https://github.com/dex0o0/dexflux/actions/runs/51767234527).
- [x] Run the full `install --all` flow on the maintained Arch/Hyprland desktop; the user reported that all modules installed and worked without observed problems.
- [ ] Complete and record the real Rofi parser/visual check; this is distinct from the successful headless CI jobs.
- [x] Document core runtime requirements and Hyprland API baseline in `docs/compatibility.md`. Awww cache layouts remain best-effort; a minimum certified Awww version is not claimed until real cache fixtures are collected.

**Phase exit criteria:** core installer transactions are backup/rollback based and serialized; uninstall detects modifications; batch install preflights all modules; diagnostics are read-only; XDG paths and Manifest v1 are documented and tested. Ubuntu and clean Arch CI plus all quality gates are green. The full installation has been exercised on the maintained desktop. The remaining explicit closeout item is the real Rofi parser/visual review.

---

## Phase 2 — Wallpaper Provider & Quickshell Visualizer

**Goal:** expose the current wallpaper and palette per monitor, then use that data in the existing Quickshell visualizer.

### Wallpaper Provider

- [x] Review and merge the initial Wallpaper Sync foundation (PR [#2](https://github.com/dex0o0/dexflux/pull/2)).
- [x] Add a read-only provider using Awww's supported `awww query -j` interface.
- [x] Expose a versioned JSON schema with independent monitor metadata, wallpaper paths, availability, monitor filtering, and strict validation (PR [#16](https://github.com/dex0o0/dexflux/pull/16)).
- [x] Preserve the cache-based Wallpaper Sync command and the focused-monitor compatibility symlink.
- [x] Handle missing/no wallpaper data, invalid provider JSON, duplicate monitor names, and strict validation failures in regression tests.
- [x] Keep Wallust refresh optional and explicit via `wallpaper-sync.sh --wallust`; it is not run automatically.
- [ ] Collect and retain representative real Awww outputs from the maintained desktop as compatibility fixtures; do not claim a certified minimum Awww version until these are covered.

### Per-monitor color palettes

- [x] Generate an isolated Wallust palette JSON for each active Awww monitor (PR [#17](https://github.com/dex0o0/dexflux/pull/17)).
- [x] Associate each palette with its monitor and wallpaper; cache by monitor, wallpaper path, modification time, and file size under the XDG cache directory.
- [x] Isolate Wallust with a temporary config/template, disabled hooks, and skipped terminal sequences; do not read or modify the user's global Wallust configuration.
- [x] Provide built-in fallback colors when palette generation or image access fails.
- [x] Refresh provider data periodically so wallpaper changes can update the corresponding monitor palette.
- [ ] Record a live two-monitor validation covering different wallpapers, wallpaper changes, and fallback behavior.

### Quickshell Visualizer integration

- [x] Locate and inspect the existing Quickshell visualizer source before changing it.
- [x] Make each spectrum panel load and watch only its own monitor palette (PR [#17](https://github.com/dex0o0/dexflux/pull/17)).
- [x] Keep the existing `Super + Shift + V` behavior through a named-config-scoped IPC helper when the DexFlux Quickshell setup is linked (PR [#19](https://github.com/dex0o0/dexflux/pull/19)).
- [x] Add a Quickshell doctor for required commands/QML imports and optional feature dependencies; it reports missing tools without installing packages.
- [ ] Record a live check that independent palettes remain correct when the visualizer is opened on internal and external displays.

**Phase exit criteria:** each visualizer instance uses the palette for its own display, wallpaper changes refresh the matching palette, and missing palettes degrade to built-in colors. The implementation and regression tests are merged; representative real-device validation remains to be recorded.

---

## Phase 3 — Network Inspector

**Goal:** inspect network state and let the user assign different network interfaces to different applications or workloads.

### Network visibility

- [ ] Discover network interfaces and report link state, addresses, gateways, DNS, routes, and metrics.
- [ ] Explain the active default route and show policy-routing rules.
- [ ] Inspect DNS resolution and basic reachability without changing network settings.
- [ ] Detect conflicts with NetworkManager, systemd-networkd, firewalld/nftables, VPNs, and existing routing tools.

### Per-application / per-workload routing

- [ ] Design an explicit mapping from application or workload to network interface/profile.
- [ ] Evaluate Policy Routing, packet marks, cgroup-based classification, and other supported Linux mechanisms.
- [ ] Do not treat route metrics alone as per-application routing; metrics select routes, not application ownership.
- [ ] Support launching a command through a selected network profile where practical.
- [ ] Support persistent application rules only after the user explicitly enables them.
- [ ] Coordinate with the user's existing InterMux routing setup; detect it and avoid overwriting or duplicating its rules.
- [ ] Provide status, explain, dry-run, apply, and rollback operations.
- [ ] Handle interfaces disappearing, reconnecting, changing addresses, or losing their gateway.

### Network safety

- [ ] Keep inspection commands read-only.
- [ ] Show the exact rules that would be changed before applying them.
- [ ] Back up the relevant rules and automatically roll back on failed activation where possible.
- [ ] Never flush firewall rules or replace the global routing table as a shortcut.

**Phase exit criteria:** the user can route selected apps/workloads over different NICs, understand why traffic takes a given path, and revert changes without disturbing unrelated network policy.

---

## Phase 4 — Smart Power Profiles

**Goal:** provide understandable power/performance profiles while coordinating existing system tools.

- [x] Add the optional `sleep-manager` helper for policy-aware suspend/hibernate checks; wire the migrated `XF86Sleep` key to Suspend with a Hibernate fallback and provide an explicit Hibernate shortcut when the module is installed.
- [ ] Detect available power-management backends and hardware capabilities instead of assuming a specific laptop or GPU.
- [ ] Define Balanced, Power Saver, Performance, Gaming, and Custom profiles.
- [ ] Evaluate and coordinate `power-profiles-daemon`, `tuned`, CPU frequency policy, platform profiles, and other available backends.
- [ ] Integrate with GameMode rather than creating a competing gaming mode.
- [ ] Define backend priority and conflict detection; never let multiple backends fight over the same setting.
- [ ] Show the active profile and the settings each backend controls.
- [ ] Make profile changes reversible and preserve the user's pre-existing state.
- [ ] Offer dry-run and read-only diagnostics.

**Phase exit criteria:** a profile changes only supported settings, reports what it changed, and can restore the previous state safely.

---

## Phase 5 — Workflow Manager

**Goal:** prepare the desktop for a task through named, reproducible scenes.

Initial scene ideas:

- **Rust Development:** editor, terminal sessions, documentation/browser, and selected workspaces.
- **Gaming:** game launcher, optional GameMode, and relevant power profile.
- **Research:** browser, notes, PDF/document tools, and research workspaces.
- **Writing:** editor, reference material, and a distraction-minimized layout.

Tasks:

- [ ] Define a declarative scene format and validate it before activation.
- [ ] Support app groups, commands, environment variables, and workspace placement.
- [ ] Add `scene list`, `scene show`, `scene activate`, and `scene stop` commands.
- [ ] Integrate optional power and network profiles through their public APIs.
- [ ] Avoid killing or moving unrelated user applications.
- [ ] Support dry-run, partial-failure reporting, and safe rollback of scene-owned changes.
- [ ] Keep the scene engine independent from any one terminal multiplexer.

**Phase exit criteria:** scenes are predictable, inspectable, and do not disturb applications or workspaces they do not own.

---

## Phase 6 — Integration, Documentation & Stable Release

- [x] Port the personal helper collection as an opt-in module; keep backup copies, live keybinds, and private configuration out. The supplied `brightness-control` and `rofi-search` ELF compatibility helpers are retained there; reproducible builds are also available through the separate pinned-source `hyprtools` module.
- [x] Package the supplied Quickshell overview/search and CAVA spectrum as an opt-in named configuration; per-monitor palettes are now implemented (PR [#17](https://github.com/dex0o0/dexflux/pull/17)).
- [x] Package the supplied Rofi theme collection as an opt-in `rofi-config` module, then fix the duplicated brightness theme, column typos, wallpaper declarations, and redesign the calculator theme (PRs #10 and #11). Optional interactive Rofi front-ends remain separate follow-up work; keep the CLI usable without Rofi.
- [x] Add the read-only official repository update-status helper for Waybar (`waybar-updates`).
- [ ] Add further Waybar modules only where they provide useful at-a-glance state.
- [x] Expose documented Quickshell integration points, named-config-scoped IPC, and a dependency doctor through the optional module (PRs [#18](https://github.com/dex0o0/dexflux/pull/18) and [#19](https://github.com/dex0o0/dexflux/pull/19)).
- [x] Preserve the spectrum toggle through guarded, named-config-scoped shortcuts in the optional `hyprland-config` Lua payload; the Quickshell module itself does not alter live user keybinds (PR [#19](https://github.com/dex0o0/dexflux/pull/19)).
- [ ] Publish English and Persian documentation.
- [ ] Provide installation, upgrade, uninstall, backup, restore, and troubleshooting guides.
- [x] Run the automated suite in the clean Arch Linux CI container and test the full `install --all` flow on the maintained Arch/Hyprland setup; keep the real Rofi parser/visual check as a separate open item.
- [ ] Review permissions, filesystem boundaries, network changes, and service behavior.
- [ ] Define compatibility policy and release/versioning rules.
- [ ] Prepare a `v1.0.0` release only after all required checks pass.

## Phase 1 closeout status

The Core Foundation implementation is merged (PR [#13](https://github.com/dex0o0/dexflux/pull/13)).
The Ubuntu integration suite, clean Arch Linux job, ShellCheck, shfmt, Ruff, and
mypy passed in [CI run #51767234527](https://github.com/dex0o0/dexflux/actions/runs/51767234527).
The batch-installer follow-up is also merged (PR
[#20](https://github.com/dex0o0/dexflux/pull/20)); all three CI jobs passed in
[CI run #51783299516](https://github.com/dex0o0/dexflux/actions/runs/51783299516).
The maintainer has run the full `install --all` workflow on the maintained
Arch/Hyprland desktop and reported no observed problems. Keep the separate
Rofi parser/visual review open until it is explicitly recorded; headless CI
does not prove visual correctness.

## Development workflow

- Work in a focused branch for each feature or coherent change set.
- Open a pull request for every change; do not push feature work directly to `master`.
- Keep PRs small enough to review and test independently.
- Run the relevant local tests and CI before requesting review.
- Do not merge PRs or apply desktop/system changes without explicit user approval.
- Update this file when a task is implemented, deferred, or its scope changes.

## Future ideas / not yet committed

- [ ] **v2/v3 — Desktop Actions:** consider a shared Python dispatcher for Rofi, wallpaper, screenshot, device, settings/preset, and Waybar actions. Keep this deferred until the current script integrations are stable; do not port the upstream dispatcher wholesale without auditing each action and dependency.
- [ ] **v2/v3 — Hyprtoolkit theme:** review the upstream `hyprtoolkit.conf`, test compatibility with the installed Hyprtoolkit/hyprpolkitagent versions, and decide whether it belongs in an opt-in theme module.

Keep additional ideas here without expanding the initial delivery scope. Promote an item into a numbered phase only after its value, dependencies, and safety implications are understood.
