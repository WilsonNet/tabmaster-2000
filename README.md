<div align="center">
  <img src="assets/logo.svg" alt="TabMaster 2000 logo" width="96" height="96" />
  <h1>TabMaster 2000</h1>
  <p><strong>Keyboard-driven guitar &amp; music practice workstation for YouTube tab videos.</strong></p>
  <p>Built with <a href="https://odin-lang.org/">Odin</a>, <a href="https://github.com/WilsonNet/vinland-ui">vinland-ui</a>, embedded <code>libmpv</code>, and <code>yt-dlp</code>.</p>
</div>

---

## Why TabMaster 2000?

Learning guitar tabs or songs from YouTube inside a web browser is clunky: scrubbing back to the same riff takes a mouse, slowing down messes with focus, and browser tabs pile up.

**TabMaster 2000** replaces browser tabs with a compact, keyboard-only practice console designed to sit cleanly in a **1/3 monitor split** (`540x900`) beside your terminal or editor:

- **POSIX XDG Storage**: Saves URLs, folders, playback speeds, and section bookmarks in `~/.config/tabmaster-2000/library.json` (plain git-friendly JSON) while caching downloaded video binaries separately in `~/.cache/tabmaster-2000/videos/` on demand with `yt-dlp`.
- **Embedded `libmpv` playback**: Pitch-corrected slow-down (`0.25x`–`2.00x`), `±5s` / `±1s` seeking, and `1-frame` stepping rendered directly inside the native `vinland-ui` window.
- **Bookmarks & Breath Loop Engine**: Mark `A` (`i`) and `B` (`o`), save named section bookmarks (`b`), update a bookmark's saved speed on the fly with `s`, loop a single section or cycle through all bookmarks (`t` / `T`), and pause automatically for a configurable **Breath Rest Interval** (`5s` default, `0–30s` via `r` / `R`) on the opening frame between reps.
- **Vim + Curated `mpv` Keymap**: Keeps essential seek/speed/volume bindings (`h`/`l`, `H`/`L`, `,`/`.`, `[`/`]`, `s`, `Space`) while stripping unrelated `mpv` bindings so Vim and loop keys never collide.
- **Context-Aware Help (`F1` / `?`)**: Press `F1` anywhere to view shortcuts tailored to your active pane (`Library`, `Player`, or `Bookmarks`).

---

## Documentation

- **[Storage & POSIX XDG Layout](docs/storage.md)** — Where `library.json` and downloaded videos live, env vars, CLI flags, and git dotfiles setup
- **[Keyboard Shortcuts](docs/shortcuts.md)** — Full Vim + curated `mpv` + bookmark/loop reference
- **[Practice Workflow & Split Layout](docs/workflow.md)** — 1/3-split setup, inward Library drawer, hideable Bookmarks (`B`), and progressive speed training
- **[Example Library](examples/library.json)** — Starter JSON schema & sample song
- **[Product Spec](PRODUCT.md)** & **[Design System](DESIGN.md)**

---

## Prerequisites

- [Odin](https://odin-lang.org/) (`dev-2026-11` or compatible)
- Sibling checkout of [`vinland-ui`](../vinland-ui) at `../vinland-ui` (or override via `VINLAND_DIR=/path/to/vinland-ui`)
- `libmpv` development headers & shared library (`mpv` / `libmpv-dev`)
- `SDL3` (required by `vinland-ui`)
- [`yt-dlp`](https://github.com/yt-dlp/yt-dlp) and `ffmpeg` on `PATH`

---

## Build & Run

```bash
./build.sh
./build/tabmaster-2000
```

CLI overrides (see [docs/storage.md](docs/storage.md)):
- `--config-dir <dir>`: Override `$XDG_CONFIG_HOME/tabmaster-2000`
- `--cache-dir <dir>`: Override `$XDG_CACHE_HOME/tabmaster-2000`
- `--data <dir>`: Override both config and cache directories together
- `--seed <dir>`: Seed `library.json` and `videos/` when initializing an empty target directory

---

## Quick Keybindings

Press **`F1`** or **`?`** inside the app for the full context-aware reference (or see [docs/shortcuts.md](docs/shortcuts.md)).

| Key | Action |
|---|---|
| `1` / `Ctrl+b` | Toggle inward **Library** drawer over video |
| `B` | Show / hide **Bookmarks** panel (sidebar or bottom list) |
| `h` / `l` · `Left` / `Right` | Seek `-5s` / `+5s` |
| `H` / `L` · `Shift+Left/Right` | Fine seek `-1s` / `+1s` |
| `,` / `.` | Step `-1` / `+1` video frame |
| `[` / `]` · `Backspace` | Speed `-10%` / `+10%` · Reset `1.00x` |
| `s` | Save current practice speed to active bookmark |
| `i` / `o` / `b` | Set Loop In (`A`), Loop Out (`B`), Save Bookmark |
| `t` / `T` | Toggle Loop ON/OFF · Toggle `Single` / `Cycle All` |
| `r` / `R` | Breath rest interval `-1s` / `+1s` (`5s` default) |
| `Space` | Play / pause (or skip active Breath countdown) |

---

## Testing

```bash
# Odin unit tests (XDG path resolution, YouTube ID parsing, JSON round-trip, loop/breath state machine)
odin test tests -collection:vinland=../vinland-ui

# Generate synthetic video fixture & run headless vinland-ui e2e suite
tests/e2e/make_test_video.sh
../vinland-ui/build/vui-test --out tests/e2e/out tests/e2e/app.vt
```
