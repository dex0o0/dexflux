# Installer trust model and filesystem boundaries

## Intended operating model

DexFlux installs user-selected module payloads for the current desktop account.
The installer refuses to run as root and does not use `sudo`. It does not
install packages, modify system services, edit boot settings, change firewall
policy, or activate desktop configuration.

The repository checkout is treated as trusted project input. A module is not
executed by the installer: the installer validates its manifest and copies
only the declared regular files. Running a copied program later is an explicit
user action and remains subject to that program's own behavior and dependencies.

## Protected data and invariants

- Existing module directories are moved to a timestamped backup before a
  replacement is activated.
- Uninstall moves the entire module directory into a backup; it does not
  recursively erase module contents.
- Installed-state records store a SHA-256 digest so uninstall can detect
  modifications made after installation.
- Uninstall refuses missing, invalid, or changed integrity records unless
  `--force` is explicit. A forced uninstall still retains the full module
  directory in its backup.
- Restore validates its metadata, rejects symlinked backup paths, and checks
  whether the currently installed module changed after the backup was made.
- A per-user `flock` serializes DexFlux install, restore, and uninstall
  transactions.
- Data and state directories must be on the same filesystem for rename-based
  activation and rollback. DexFlux stops rather than silently using a
  non-atomic cross-filesystem move.
- Storage directories are user-owned and created with restrictive permissions;
  installed-state files use mode `0600`.

## Path and manifest validation

Manifest entries are relative paths beneath a module's `payload/` directory.
The parser rejects absolute paths, empty or dot path components, traversal,
control characters, duplicate entries, malformed fields, unsafe modes,
symlinked parent directories, and non-regular payload files. Spaces and
nested directories are supported.

The installer checks each storage-path component for symlinks and refuses
symlinked module destinations, backup directories, lock files, and metadata.
These checks protect against accidental redirection and common configuration
mistakes.

## Explicit limits

The installer is not a sandbox and does not claim protection from malicious
code already running as the same Unix user. The shell implementation checks
filesystem components before operating on them, but it cannot make every
check-and-use sequence atomic against a hostile same-user process racing those
checks. The lock coordinates DexFlux instances only; unrelated programs do
not participate in it.

The module source tree and the user's home directory are therefore trust
boundaries. Do not run DexFlux from an untrusted checkout, and do not treat
these user-local controls as a defense against a compromised account.

## Recovery guidance

- Use `install --dry-run` to inspect the selected module and planned paths.
- Use `uninstall --dry-run` before removing an installed module.
- Review a changed module before choosing `uninstall --force`.
- Use the backup identifier printed by uninstall with `restore BACKUP_ID` to
  recover the preserved module.
- Do not manually edit backup metadata or move backup directories while a
  DexFlux transaction is in progress.
