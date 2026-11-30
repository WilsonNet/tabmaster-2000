<div align="center">
  <img src="assets/logo.svg" alt="TabMaster 2000 logo" width="96" height="96" />
  <h1>TabMaster 2000</h1>
  <p><strong>Keyboard-driven guitar &amp; music practice workstation for YouTube tab videos.</strong></p>
  <p>Built with <a href="https://odin-lang.org/">Odin</a>, <a href="https://github.com/WilsonNet/vinland-ui">vinland-ui</a>, embedded <code>libmpv</code>, and <code>yt-dlp</code>.</p>
</div>

---

## Why TabMaster 2000?

Learning guitar tabs or songs from YouTube inside a web browser is clunky: scrubbing back to the same riff takes a mouse, slowing down messes with focus, and browser tabs pile up.

**TabMaster 2000** replaces browser tabs with a distraction-free, keyboard-only practice console:

- **Git-friendly library (`data/library.json`)**: Save YouTube URLs, folders, playback speeds, and section bookmarks in clean, diffable JSON. Downloaded video binaries stay in `data/videos/` (git-ignored) and are fetched on demand with `yt-dlp`.
- **Embedded `libmpv` playback**: Pitch-corrected slow-down (`0.25x`–`2.00x`), exact frame stepping, and smooth seeking rendered directly inside the native `vinland-ui` window.
- **Bookmarks & Breath Loop Engine**: Mark `A` (`i`) and `B` (`o`), save named section bookmarks (`b`), loop a single section or cycle through all bookmarks (`t` / `T`), and pause automatically for a configurable **Breath Rest Interval** (`5s` default, adjustable `0–30s` with `r` / `R`) on the opening frame so you have time to breathe and place your fingers before the next rep.
- **Vim + Curated `mpv` Keymap**: Keeps essential speed, seek, and volume controls while stripping unrelated `mpv` bindings (subtitles, shaders, screenshots, track switching) so Vim navigation and loop keys never collide.
- **Context-Aware Help (`F1` / `?`)**: Press `F1` anywhere to view shortcuts tailored to the currently focused pane (`Library`, `Player`, or `Bookmarks`).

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

Options:
- `--data <dir>`: Use a custom data directory (default: `data`).
- `--seed <dir>`: Seed `<dir>/library.json` and `<dir>/videos` if `<data>` is empty.

---

## Keyboard Shortcuts

Press **`F1`** or **`?`** inside the app for the live context-aware cheat sheet.

### Global Vim Navigation
| Key | Action |
|---|---|
| `1` / `Ctrl+b` | Toggle inward **Library** drawer over the video |
| `B` | Show / hide the **Bookmarks** panel (sidebar or bottom list) |
| `2` / `3` | Focus **Player** / **Bookmarks** pane |
| `Ctrl+h` / `Ctrl+l` or `Tab` | Switch focus between Player and Bookmarks |
| `/` | Open Library drawer and search by title, channel, or folder |
| `a` | Add a new YouTube URL to the library |
| `F1` / `?` | Toggle context-aware help overlay |
| `Esc` / `q` | Close drawer/overlay/breath loop, or quit |

### Curated `mpv` Playback & Speed (Always Active)
| Key | Action |
|---|---|
| `Space` | Play / pause (or skip active Breath countdown) |
| `h` / `l` or `Left` / `Right` | Seek `-5s` / `+5s` |
| `H` / `L` or `Shift+Left` / `Right` | Fine seek `-1s` / `+1s` |
| `,` / `.` | Step backward / forward `1` video frame |
| `[` / `]` | Speed `-10%` / `+10%` (pitch-locked) |
| `{` / `}` | Halve / double speed |
| `Backspace` | Reset speed to `1.00x` |
| `9` / `0` / `m` | Volume down / up / mute |

### Bookmarks & Breath Loop
| Key | Action |
|---|---|
| `i` / `o` | Set Loop In (`A`) / Loop Out (`B`) at playhead |
| `b` | Save current `A–B` range as a named bookmark |
| `t` / `T` | Toggle loop ON/OFF · Toggle `Single` / `Cycle All` |
| `c` | Clear active `A–B` loop |
| `r` / `R` | Decrease / increase breath rest interval (`0–30s`, default `5s`) |
| `n` / `p` | Jump to next / previous bookmark & loop |

### Pane-Specific Vim Keys
- **Library (`1`)**: `j`/`k` move, `g`/`G` top/bottom, `Enter` play (downloads via `yt-dlp` if missing), `d` download only, `f` cycle folder filter, `x` remove from library.
- **Bookmarks (`3`)**: `j`/`k` move, `g`/`G` first/last, `Enter` jump & loop, `e` edit label/speed/rest, `s` save current speed onto bookmark, `x` delete bookmark.

---

## Testing

```bash
# Odin unit tests (YouTube ID parsing, folder sanitization, JSON round-trip, loop/breath state machine)
odin test tests -collection:vinland=../vinland-ui

# Generate synthetic video fixture & run headless vinland-ui e2e suite
tests/e2e/make_test_video.sh
../vinland-ui/build/vui-test --out tests/e2e/out tests/e2e/app.vt
```

---

## Git-Friendly Data Layout

```text
data/
  library.json          # Tracked in git (URLs, folders, speeds, bookmarks)
  videos/               # Git-ignored (downloaded locally on demand via yt-dlp)
    weezer/
      -lYZ1sqtD-Q.mp4
```
