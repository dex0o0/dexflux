# DexFlux module manifest — v1

Each module has a UTF-8 `manifest.tsv` file. It is an explicit allowlist of
payload files that the installer may stage and install.

## Record format

Every non-empty, non-comment line contains exactly two fields:

```text
relative/path|mode
```

- `relative/path` is relative to the module's `payload/` directory.
- `mode` is an octal permission mode written as three or four digits, for
  example `755`, `0755`, or `0644`.
- Exactly one `|` separator is required.
- Blank lines and lines whose first character is `#` are ignored.
- Nested paths and spaces in path components are supported.
- Paths must not be absolute, contain empty, `.`, or `..` components,
  include control characters, or contain the field separator `|`.

The current row format is schema v1. A comment such as
`# dexflux-manifest-v1` may be used as a human-readable marker; it is not a
record and is ignored by the parser. Do not add columns to v1 rows. Future
metadata that changes installation semantics must use a new explicitly
versioned schema rather than silently extending this format.

## Payload requirements

- `manifest.tsv`, `payload/`, and every listed file must be regular
  non-symlinked filesystem entries of the expected type.
- Every parent directory of a listed path must exist and must not be a
  symlink.
- Listed payload files must be regular files.
- Setuid, setgid, and sticky permission bits are forbidden.
- Unlisted payload files are ignored and never installed. This is intentional:
  the manifest remains the allowlist, not an inventory-equality requirement.

## Optional module metadata

Metadata is kept outside the row format:

- `README.md` — module purpose, usage, dependencies, and safety notes.
- `requires.txt` — optional newline-separated executable names checked before
  installation. Blank lines and lines beginning with `#` are ignored.
- `NOTICE.md`, `NOTICE-*.md`, or `licenses/` — attribution and license
  notices for bundled or adapted content.

These files are repository-side metadata. Only entries in `manifest.tsv`
are copied into the installed module directory.

## Validation contract

The installer rejects malformed rows, duplicate paths, unsafe path components,
missing files, symlinked payload parents, invalid modes, and malformed
`requires.txt` entries. Tests cover nested paths, spaces, comments, malformed
records, traversal, duplicate paths, symlinked parents, and special modes.
