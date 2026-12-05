# Project Changelog

Tracks real product and release progress.

## [Unreleased]

## [0.1.7] - 2026-12-05

- Write portable SHA-256 files that verify beside the downloaded archives.

- Add command-specific `--help` and show the config path on stderr with `-v` or `--verbose`.
- Resolve configuration and updates from the same marked installation, with a public default at `~/.shelve` and support for existing Toolbelt homes.
- Pin the stable release and verify the candidate version before replacing the installed command.

## [0.1.6] - 2026-10-31

- Add bounded, metadata-only local product usage evidence; preserve business and recovery state.

## [0.1.5] - 2026-10-28

- Toolbelt migration: use `~/.toolbelt/<name>` for custom installations and update project-path references where applicable.

## [0.1.4] - 2026-10-09

### Fixed

- Let Esc cancel folder and source-file menus immediately, including after partial input, matching Hop; restore terminal input mode on exit. Ctrl-C and Ctrl-D also cancel.

## [0.1.3] - 2026-09-14

### Changed

- Sort every section's explicit items by full resolved path before display.

## [0.1.2] - 2026-09-14

### Added

- Added config version 2 sections with explicit roots, required ordered items at any descendant depth, and path deduplication.

### Changed

- Made `<sector>0` stable for version 2 sections instead of inferring the root from their current entries, while preserving legacy `[[locations]]` configs.
- Use the same explicit folder list for open and move without `move_here`, reject items outside their configured root, show parent context for deep items, and fix expansion of the exact `~` home path.

## [0.1.1] - 2026-09-05

### Changed

- Replaced the two-pane picker with Hop-style lettered sectors, numbered entries, actual folder names, and parent paths.
- Unified open and move menu colors, spacing, short prompts, and home-relative paths; long source filenames appear on a separate line.
- Added `shelve open A1` for direct navigation and `<sector>0` to open a group root without listing it as an entry.
- Require explicit source-file selection before asking for PDF destinations. Multiple file codes are supported, nothing is preselected, and cancelling preserves all files.
- Keep destination codes consistent between open and move while enforcing `move_here` restrictions.
- Bare `shelve` displays help; folder navigation uses `shelve open`.

## [0.1.0] - 2026-08-31

### Added

- Added `open` with a grouped, terminal-adaptive folder picker and bounded navigation.
- Added safe PDF batch planning and moves without overwriting existing files.
- Added universal starter locations driven entirely by user configuration.
- Added `update`, `-V`, and checksum-verified GitHub Release installation for Apple Silicon and Intel macOS.
