<div align="center">
  <img src="assets/logo.svg" alt="TabMaster 2000 logo" width="96" height="96" />
  <h1>TabMaster 2000</h1>
  <p><strong>Keyboard-driven guitar &amp; music practice workstation for YouTube tab videos.</strong></p>
  <p>Built with <a href="https://odin-lang.org/">Odin</a>, <a href="https://github.com/WilsonNet/vinland-ui">vinland-ui</a>, embedded <code>libmpv</code>, and <code>yt-dlp</code>.</p>
  <p><strong>Website &amp; Docs:</strong> <a href="https://wilsonnet.github.io/tabmaster-2000/">https://wilsonnet.github.io/tabmaster-2000/</a></p>
  <p><a href="docs/workflow.md">Workflow Guide</a> · <a href="docs/shortcuts.md">Shortcuts</a> · <a href="docs/storage.md">Storage Layout</a></p>
</div>

---

## Demo & Screenshots

> Watch the **10-second `540x900` 1/3-split demo clip** ([`docs/media/demo.mp4`](docs/media/demo.mp4)) or explore the live player on the [TabMaster 2000 website](https://wilsonnet.github.io/tabmaster-2000/).

<table>
  <tr>
    <td align="center" width="33%">
      <a href="docs/media/split-practice.png"><img src="docs/media/split-practice.png" alt="1/3 Monitor Split Practice Mode" width="240" /></a><br/>
      <strong>1/3 Split Practice</strong><br/>
      <sub>Video stage + loop ruler + compact controls + bookmarks below</sub>
    </td>
    <td align="center" width="33%">
      <a href="docs/media/split-breath.png"><img src="docs/media/split-breath.png" alt="Breath Rest Countdown Banner" width="240" /></a><br/>
      <strong>Breath Rest Countdown</strong><br/>
      <sub>Docks below video so opening guitar tabs stay unobstructed</sub>
    </td>
    <td align="center" width="33%">
      <a href="docs/media/split-library-drawer.png"><img src="docs/media/split-library-drawer.png" alt="Inward Library Drawer" width="240" /></a><br/>
      <strong>Inward Library Drawer (<code>1</code>)</strong><br/>
      <sub>Slides over the left edge only when picking or adding songs</sub>
    </td>
  </tr>
</table>

<p align="center">
  <a href="docs/media/wide-desktop.png"><img src="docs/media/wide-desktop.png" alt="Wide Desktop 1280x760 Layout" width="760" /></a><br/>
  <sub><strong>Wide Desktop (<code>&gt;= 960px</code>):</strong> full-height stage + right Bookmarks rail (toggleable with <code>B</code>). See <a href="docs/shortcuts.md">Shortcuts</a> for the context-aware <code>F1</code> overlay (<a href="docs/media/split-help.png">preview</a>).</sub>
</p>

---

## Why TabMaster 2000?

Learning guitar tabs or songs from YouTube inside a web browser is clunky: scrubbing back to the same riff takes a mouse, slowing down messes with focus, and browser tabs pile up.

**TabMaster 2000** replaces browser tabs with a compact, keyboard-only practice console designed to sit cleanly in a **1/3 monitor split** (`540x900`) beside your terminal or editor:

- **POSIX XDG Storage**: Saves URLs, folders, playback speeds, and section bookmarks in `~/.config/tabmaster-2000/library.json` (plain git-friendly JSON) while caching downloaded video binaries separately in `~/.cache/tabmaster-2000/videos/` on demand with `yt-dlp`.
- **Embedded `libmpv` playback**: Pitch-corrected slow-down (`0.25x`–`2.00x`), `±5s` / `±1s` seeking, and `1-frame` stepping rendered directly inside the native `vinland-ui` window.
- **Bookmarks & Breath Loop Engine**: Mark `A` (`i`) and `B` (`o`), save named section bookmarks (`b`), update a bookmark's saved speed on the fly with `s`, loop a single section or cycle through all bookmarks (`t` / `T`), and pause automatically for a configurable **Breath Rest Interval** (`5s` default, `0–30s` via `r` / `R`) on the opening frame between reps.
- **Vim + Curated `mpv` Keymap**: Keeps essential seek/speed/volume bindings (`h`/`l`, `H`/`L`, `,`/`.`, `[`/`]`, `-`/`=`, `_`/`+`, `s`, `Space`) while stripping unrelated `mpv` bindings so Vim and loop keys never collide.
- **Context-Aware Help (`F1` / `?`)**: Press `F1` anywhere to view shortcuts tailored to your active pane (`Library`, `Player`, or `Bookmarks`).

---

## Documentation

- **[Storage & POSIX XDG Layout](docs/storage.md)** — Where `library.json` and downloaded videos live, env vars, CLI flags, and git dotfiles setup
- **[Keyboard Shortcuts](docs/shortcuts.md)** — Full Vim + curated `mpv` + bookmark/loop reference
- **[Practice Workflow & Split Layout](docs/workflow.md)** — 1/3-split setup, inward Library drawer, hideable Bookmarks (`B`), and progressive speed training
- **[Example Library](examples/library.json)** — Starter JSON schema & sample song
- **[Changelog](CHANGELOG.md)** — Release history and notable changes
- **[Product Spec](PRODUCT.md)** & **[Design System](DESIGN.md)**

---

## Quick Install (macOS & Linux)

Install the latest prebuilt release binary with one command:

```bash
curl -fsSL https://wilsonnet.github.io/tabmaster-2000/install.sh | sh
tabmaster-2000
```

- **Supported platforms**: macOS (Apple Silicon `arm64` & Intel `x86_64`) and Linux (`x86_64`).
- **SHA-256 verified**: Downloads from [GitHub Releases](https://github.com/WilsonNet/tabmaster-2000/releases/latest) and verifies `SHA256SUMS.txt` automatically.
- **Runtime dependencies**: On macOS, installs missing Homebrew packages (`mpv`, `sdl3`, `yt-dlp`, `ffmpeg`) automatically; on Linux, `libSDL3` is bundled and any missing system packages (`libmpv`, `yt-dlp`, `ffmpeg`) are detected with the exact install command.
- **Optional overrides**: `TABMASTER_VERSION=v0.1.0`, `TABMASTER_INSTALL_DIR=/custom/bin`, `TABMASTER_DATA_DIR=/custom/share`, or `--skip-deps`.

---

## Prerequisites

- [Odin](https://odin-lang.org/) (`dev-2026-11` or compatible)
- Sibling checkout of [`vinland-ui`](../vinland-ui) at `../vinland-ui` (or override via `VINLAND_DIR=/path/to/vinland-ui`)
- `libmpv` development headers & shared library (`mpv` / `libmpv-dev`)
- `SDL3` (required by `vinland-ui`)
- [`yt-dlp`](https://github.com/yt-dlp/yt-dlp) and `ffmpeg` on `PATH`

---

## Build from Source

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
| `[` / `]` · `-` / `=` · `_` / `+` | Speed `±10%` · Fine `±5%` · Micro `±1%` |
| `Backspace` | Reset speed to `1.00x` |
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

---

## License

Licensed under the [GNU General Public License v3.0 (GPL-3.0)](LICENSE).
