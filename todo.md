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
- [ ] Keep modules independently installable and removable.
- [ ] Prefer user-level operation. Any unavoidable privileged operation must be isolated, explained, and explicitly authorized.
- [ ] Never silently rewrite existing Hyprland, Waybar, Rofi, Quickshell, firewall, network, power, or startup configuration.

## Current repository status

**Snapshot:** 2026-12-25, after PR [#12](https://github.com/dex0o0/dexflux/pull/12) was merged; Phase 1 implementation is in [PR #13](https://github.com/dex0o0/dexflux/pull/13).

- [x] PRs **#1–#12 are merged** into `master`; Phase 1 is implemented on the open review branch `feat/core-foundation-completion` (PR #13).
- [x] The repository contains **9 opt-in modules**: `hyprland-config`,
  `hyprtools`, `personal-scripts`, `quickshell`, `remind-rofi`,
  `rofi-config`, `sleep-manager`, `wallpaper-sync`, and
  `waybar-updates`.
- [x] **Installer foundation and hardening:** explicit manifest allowlists,
  validation of paths/modes, backup metadata checks, safe restore behavior,
  rollback improvements, and failure-injection tests (PRs [#1](https://github.com/dex0o0/dexflux/pull/1),
  [#3](https://github.com/dex0o0/dexflux/pull/3), and
  [#6](https://github.com/dex0o0/dexflux/pull/6)).
- [x] **Wallpaper Sync:** version-independent Awww cache discovery and a
  stable user-local wallpaper path (PR [#2](https://github.com/dex0o0/dexflux/pull/2));
  real multi-monitor/provider behavior is still incomplete.
- [x] **Personal integrations:** script collection and Hyprland configuration
  migrated as opt-in modules; targeted migration corrections and audit notes
  are included (PRs [#5](https://github.com/dex0o0/dexflux/pull/5) and
  [#9](https://github.com/dex0o0/dexflux/pull/9)).
- [x] **Quickshell:** overview, search, and CAVA spectrum packaged as a separate
  named configuration (PR [#8](https://github.com/dex0o0/dexflux/pull/8)).
- [x] **Rofi:** 24 supplied themes packaged, then duplicate/typo issues fixed
  and calculator theme redesigned (PRs [#10](https://github.com/dex0o0/dexflux/pull/10)
  and [#11](https://github.com/dex0o0/dexflux/pull/11)).
- [x] Supporting modules include policy-aware sleep actions, read-only Waybar
  update status, the Remind front-end, and the pinned-source HyprTools builder.
- [x] PR #11's full CI suite passed: 25 Python unit tests plus the repository
  integration checks. The real Rofi parser check was skipped because Rofi was
  not installed on the runner; desktop-level visual testing is still needed.
- [x] **Core Foundation implementation and automated validation:** PR #13 adds
  XDG-aware paths, Manifest v1, backup-based uninstall, read-only doctor, a
  versioned JSON contract, threat-model documentation, expanded regression
  tests, and CI quality gates. Ubuntu integration tests, clean Arch tests, and
  quality checks all passed in [CI run #51767234527](https://github.com/dex0o0/dexflux/actions/runs/51767234527).
- [ ] **Final desktop smoke test:** verify the CLI on the maintained Arch setup
  and perform Rofi/Quickshell session checks before considering Phase 1 closed.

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

### XDG and configuration

- [x] Respect absolute `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, and `XDG_CACHE_HOME` values in the core CLI; relative values fall back to standard per-user defaults.
- [x] Audit first-party module helpers and normalize relative XDG values in Quickshell, Wallpaper Sync, HyprTools, Remind Rofi, and Waybar. The compatibility `personal-scripts` and `hyprland-config` payloads intentionally retain upstream/user-specific paths; `~/.local/bin` remains the conventional executable destination because the XDG Base Directory spec has no bin directory variable.
- [x] Add a documented `$XDG_CONFIG_HOME/dexflux/config` file with validation and a safe default (`docs/config.example`).

### Diagnostics and CLI

- [x] Implement read-only `doctor` for core command availability, XDG path safety, user configuration, source manifests/payloads, module requirements, and installed-module integrity. Session-specific and external integration probes are deliberately deferred until those integrations expose stable read-only APIs.
- [x] Standardize core CLI help, syntax/operational exit codes, error messages, and progress/warning streams.
- [x] Provide versioned JSON output (`schema_version: 1`) for `list`, `check`, and `doctor`; document the consumer contract in `docs/cli-contract.md`.
- [x] Provide `--dry-run` for core install, uninstall, and restore mutations; `check` remains read-only.

### Quality gates

- [x] Expand unit and integration tests for custom/relative XDG paths, read-only JSON diagnostics, Manifest v1 nested/spaced paths, modified-module uninstall, backup restore, and Waybar path resolution.
- [x] Add ShellCheck, `shfmt`, Ruff lint/format, and mypy quality gates to CI.
- [x] Close the `DEXFLUX_EMOJI_DATA` here-document in `RofiEmoji.sh`; the repository-wide `bash -n` pass now checks this file too.
- [x] Pass the clean Arch Linux CI job and the Ubuntu integration job; all quality gates also pass in [CI run #51767234527](https://github.com/dex0o0/dexflux/actions/runs/51767234527).
- [ ] Verify the changes on the maintained desktop, including a Rofi parser/visual check and the existing Quickshell configuration.
- [x] Document core runtime requirements and Hyprland API baseline in `docs/compatibility.md`. Awww cache layouts remain best-effort; a minimum certified Awww version is not claimed until real cache fixtures are collected.

**Phase exit criteria:** core installer transactions are backup/rollback based and serialized; uninstall detects modifications; diagnostics are read-only; XDG paths and Manifest v1 are documented and tested. Ubuntu and clean Arch CI plus all quality gates are green. The only remaining closeout item is the maintained-desktop smoke test.

---

## Phase 2 — Wallpaper Provider & Quickshell Visualizer

**Goal:** expose the current wallpaper and palette per monitor, then use that data in the existing Quickshell visualizer.

### Wallpaper Provider

- [x] Review and merge PR [#2](https://github.com/dex0o0/dexflux/pull/2).
- [ ] Validate Awww cache discovery with real cache files and more than one monitor.
- [ ] Support multiple monitors without assuming a single global wallpaper.
- [ ] Define a stable command/API for listing monitors, reading the current wallpaper, and retrieving its palette.
- [ ] Add robust handling for missing cache entries, deleted images, disconnected monitors, and unsupported Awww versions.
- [x] Keep Wallust refresh optional and explicit via `wallpaper-sync.sh --wallust`; it is not run automatically.
- [ ] Define multi-monitor provider behavior and per-monitor wallpaper lookup; an explicit monitor selector is not yet a complete provider API.
- [ ] Add fixtures based on real Awww cache formats to prevent regressions.

### Per-monitor color palettes

- [ ] Define a small, stable palette schema (background, foreground, accent, and optional additional colors).
- [ ] Associate each palette with the monitor and wallpaper that produced it.
- [ ] Cache palettes safely and invalidate them when the wallpaper changes.
- [ ] Provide a fallback palette when extraction fails; never make a consumer crash because colors are unavailable.

### Quickshell Visualizer integration

- [x] Locate and inspect the existing Quickshell visualizer source before changing it.
- [ ] Identify the monitor hosting the visualizer and request that monitor's palette.
- [ ] Update the visualizer colors when its monitor's wallpaper changes or when the visualizer moves to another monitor.
- [x] Preserve the existing `Super + Shift + V` interaction; the module exposes the `spectrum` IPC toggle and does not install or replace the user's bind.
- [ ] Test independent palettes on internal and external displays and verify graceful fallback behavior.

**Phase exit criteria:** the visualizer uses the wallpaper palette of its own display, not a machine-wide or single-wallpaper palette.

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
- [x] Package the supplied Quickshell overview/search and CAVA spectrum as an opt-in named configuration. Per-monitor palettes remain a Phase 2 follow-up.
- [x] Package the supplied Rofi theme collection as an opt-in `rofi-config` module, then fix the duplicated brightness theme, column typos, wallpaper declarations, and redesign the calculator theme (PRs #10 and #11). Optional interactive Rofi front-ends remain separate follow-up work; keep the CLI usable without Rofi.
- [x] Add the read-only official repository update-status helper for Waybar (`waybar-updates`).
- [ ] Add further Waybar modules only where they provide useful at-a-glance state.
- [x] Expose documented Quickshell integration points where appropriate through the optional module and its IPC target.
- [x] Keep the existing `Super + Shift + V` spectrum toggle intact; the module does not install or rewrite the keybind.
- [ ] Publish English and Persian documentation.
- [ ] Provide installation, upgrade, uninstall, backup, restore, and troubleshooting guides.
- [ ] Test on a clean Arch Linux install and on the maintained development setup.
- [ ] Review permissions, filesystem boundaries, network changes, and service behavior.
- [ ] Define compatibility policy and release/versioning rules.
- [ ] Prepare a `v1.0.0` release only after all required checks pass.

## Phase 1 closeout status

The implementation checklist above is complete in PR #13. The Ubuntu integration suite, clean Arch Linux job, ShellCheck, shfmt, Ruff, and mypy all pass in CI run #51767234527. The phase is not considered closed until the maintained Hyprland desktop smoke test is recorded; real Rofi parser/visual checks and the live Quickshell session cannot be inferred from headless CI.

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
