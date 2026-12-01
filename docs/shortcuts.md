# Keyboard Shortcuts

TabMaster 2000 is 100% keyboard-driven. Press **`F1`** or **`?`** inside the app at any time to open the **context-aware** cheat sheet for your active pane.

![Context-Aware F1 Shortcuts Overlay](media/split-help.png)

---

## Global Navigation & Layout

| Key | Action |
|---|---|
| `1` / `Ctrl+b` | Toggle inward **Library** drawer over the video |
| `B` (`Shift+b`) | Show / hide the **Bookmarks** panel (bottom list or right sidebar) |
| `2` / `3` | Focus **Player** / **Bookmarks** pane |
| `Tab` / `Ctrl+h` / `Ctrl+l` | Cycle pane focus |
| `/` | Open Library drawer and focus search filter |
| `a` | Add a new YouTube URL (with folder assignment) |
| `F1` / `?` | Toggle context-aware help overlay |
| `Esc` / `q` | Close modal/drawer/breath loop, or quit |

---

## Curated `mpv` Seek, Speed & Volume (Always Active)

Unrelated `mpv` defaults (subtitles, audio track switching, shaders, screenshots, pan/zoom) are stripped so Vim and loop keys never collide.

| Key | Action |
|---|---|
| `Space` | Play / pause (or immediately skip active Breath countdown) |
| `h` / `l` or `Left` / `Right` | Seek `-5s` / `+5s` |
| `H` / `L` or `Shift+Left` / `Right` | Fine seek `-1s` / `+1s` |
| `,` / `.` | Step backward / forward `1` video frame (pauses for frame-accurate inspection) |
| `[` / `]` | Decrease / increase speed by `10%` (`0.25x`–`2.00x`, pitch-locked) |
| `-` / `=` | Fine speed `-5%` / `+5%` |
| `_` / `+` (`Shift+-` / `Shift+=`) | Micro speed `-1%` / `+1%` |
| `{` / `}` | Halve / double speed |
| `Backspace` | Reset speed to `1.00x` |
| `s` | Save current speed onto active looping/selected bookmark & video |
| `9` / `0` / `m` | Volume `-5%` / `+5%` / mute |

---

## Bookmarks & Breath Loop Engine

| Key | Action |
|---|---|
| `i` / `o` | Set Loop In (`A`) / Loop Out (`B`) at current playhead |
| `b` | Save current `A–B` range as a named bookmark |
| `t` / `T` | Toggle loop ON/OFF · Toggle `Single` / `Cycle All` bookmarks |
| `c` | Clear active `A–B` loop |
| `r` / `R` | Decrease / increase breath rest interval (`0–30s`, default `5s`) |
| `n` / `p` | Jump to next / previous bookmark & loop |

---

## Pane-Specific Vim Keys

### Library Drawer (`1`)
| Key | Action |
|---|---|
| `j` / `k` (`Down` / `Up`) | Next / previous video |
| `g` / `G` | Jump to top / bottom |
| `Enter` | Play selected video (auto-downloads via `yt-dlp` if not cached) & close drawer |
| `d` | Download selected video into `~/.cache/tabmaster-2000/videos/` |
| `f` | Cycle folder filter (`All` / folders) |
| `x` | Remove selected video from `library.json` |

### Bookmarks Panel (`3`)
| Key | Action |
|---|---|
| `j` / `k` (`Down` / `Up`) | Next / previous bookmark |
| `J` / `K` (`Shift+Down` / `Shift+Up`) | Move selected bookmark down / up |
| `g` / `G` | First / last bookmark |
| `Enter` | Jump to bookmark, apply saved speed & start looping |
| `e` | Edit bookmark label, speed, or rest interval |
| `s` | Save current playback speed onto active/selected bookmark |
| `x` | Delete selected bookmark |
