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

**Snapshot:** 2026-12-25, after PR [#11](https://github.com/dex0o0/dexflux/pull/11) was merged.

- [x] PRs **#1–#11 are merged** into `master`; there are no open PRs at this snapshot.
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
- [ ] **Core Foundation is not complete.** Finish the remaining installer,
  XDG, diagnostics, CLI-contract, and quality-gate items in Phase 1 before
  treating the foundation as stable.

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
- [ ] Review remaining race/symlink edge cases around filesystem operations; document the remaining threat model.
- [ ] Define and test a stable module manifest format, including nested payload paths and optional metadata.
- [ ] Add safe uninstall support with modified-file detection and an explicit force option.

### XDG and configuration

- [ ] Respect `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME`, and `XDG_CACHE_HOME` consistently.
- [ ] Centralize path resolution so modules do not hardcode `~/.local`, `~/.config`, or `~/.cache`.
- [ ] Add a documented user configuration file with safe defaults and validation.

### Diagnostics and CLI

- [ ] Implement `dexflux doctor` as a diagnostic-only command: inspect dependencies, session details, integrations, permissions, and module health without changing the system.
- [ ] Standardize CLI help, exit codes, error messages, logging, and machine-readable output.
- [ ] Provide JSON output for commands intended for integrations, with a versioned output contract.
- [ ] Keep dry-run/check modes available for every command that can change system or user state.

### Quality gates

- [ ] Expand unit and integration tests, including failure and recovery paths.
- [ ] Add ShellCheck and formatting checks to CI; add Python lint/type checks where applicable.
- [ ] Fix and test the unterminated `DEXFLUX_EMOJI_DATA` here-document in
  `modules/personal-scripts/payload/scripts/RofiEmoji.sh`; the merged CI run
  currently emits a Bash end-of-file warning for this file.
- [ ] Test on a clean Arch Linux environment as well as the development machine.
- [ ] Document supported dependencies and the minimum supported Hyprland/Awww versions.

**Phase exit criteria:** a failed install or restore must not silently destroy the previous working state; diagnostics must be read-only; paths and module contracts must be predictable.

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
