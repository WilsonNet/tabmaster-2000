# Changelog

All notable changes to TabMaster 2000 will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-01

### Added
- `5%` (`-` / `=`, `KP-` / `KP+`) and `1%` (`_` / `+`, `Shift+-` / `Shift+=`) pitch-locked playback speed increments alongside `[` / `]` (`10%`), with 2-decimal rounding to prevent floating-point drift.
- Compact Transport Deck speed stepper (`[ - 1.00x = ] 1x`) that switches inner `-`/`=` buttons to `_`/`+` (`±1%`) while holding `Shift`.
- Bookmark reordering via `J` / `K`, `Shift+Down` / `Shift+Up`, and chevron buttons on the selected bookmark card, preserving the active loop index and persisting order to `library.json`.

### Changed
- Updated context-aware `F1` help overlay, Player/Bookmarks status bar hints, keyboard docs, and website interactive console with new speed and bookmark-reorder shortcuts.

## [0.1.1] - 2026-11-30

### Fixed
- Adopted `vinland-ui` form defaults, fixed Add URL and Bookmark modal focus/selection/`Tab` navigation, and migrated button box layout.

## [0.1.0] - 2026-11-30

### Added
- Initial TabMaster 2000 native desktop workstation built with Odin, `vinland-ui`, embedded `libmpv`, and `yt-dlp`.
- Compact 1/3-split (`540x900`) and wide desktop (`>= 960px`) layouts with Practice Loop Ruler, inward Library drawer (`1` / `Ctrl+b`), hideable Bookmarks panel (`B`), and context-aware `F1` / `?` help overlay.
- Pitch-locked slow-down (`0.25x`–`2.00x`), Vim-style seek (`h`/`l` `±5s`, `H`/`L` `±1s`, `,`/`.` 1 frame), A-B section bookmarks (`i`/`o`/`b`), global `s` speed-save, `Single` / `Cycle All` loop modes (`t`/`T`), and configurable Breath Rest countdown (`r`/`R`, `0–30s`).
- POSIX XDG storage (`~/.config/tabmaster-2000/library.json` and `~/.cache/tabmaster-2000/videos/`).
- Static documentation site, real session media captures, macOS/Linux one-line installer (`install.sh`), GNU GPL v3.0 license, and tag-triggered GitHub Release workflow.

[Unreleased]: https://github.com/WilsonNet/tabmaster-2000/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/WilsonNet/tabmaster-2000/compare/v0.1.1...v0.2.0
[0.1.1]: https://github.com/WilsonNet/tabmaster-2000/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/WilsonNet/tabmaster-2000/releases/tag/v0.1.0
