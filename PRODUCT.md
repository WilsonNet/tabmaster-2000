# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Stack

delegated: Odin + vinland-ui (SDL3 GPU Vulkan/Metal with OpenGL 3.3 fallback) + libmpv + yt-dlp (native desktop wrapper)

## Users

Guitarists and musicians learning songs from YouTube guitar tab, cover, and tutorial videos who want a distraction-free, keyboard-only practice workstation while holding an instrument.

## Product Purpose

TabMaster 2000 replaces clunky browser tabs for learning music from YouTube videos. Users maintain a git-friendly JSON list of YouTube URLs organized by folder, download videos on demand via `yt-dlp` into local git-ignored storage, and practice sections using embedded `libmpv` playback with Vim-style navigation, curated speed/seek controls, saved A-B loop bookmarks, and a configurable breath rest interval (default 5 seconds) between loop repetitions.

## Positioning

Unlike general-purpose browsers or bloated media players, TabMaster 2000 keeps every video URL, folder, and section bookmark in a clean git-tracked `library.json` (leaving heavy video binaries out of version control) and combines Vim list navigation with curated `mpv` speed/seek bindings and a dedicated between-loop rest countdown built for hands-on instrument practice.

## Operating Context

- Native Linux and macOS desktop workstation sitting on a desk or music stand at 2–3 feet viewing distance while the user holds a guitar.
- Keyboard-first flow: no mouse reach required to browse videos, download, scrub, slow down, mark A-B bounds, save bookmarks, cycle loops, or check context-aware shortcuts (`F1`).
- Offline-friendly once downloaded: library metadata lives at `~/.config/tabmaster-2000/library.json` (`$XDG_CONFIG_HOME/tabmaster-2000`, git-friendly), while downloaded video binaries cache under `~/.cache/tabmaster-2000/videos/<folder>/<id>.mp4` (`$XDG_CACHE_HOME/tabmaster-2000`, never committed to git).

## Capabilities and Constraints

- **Video Browser & Folders**: List saved YouTube URLs, filter by search (`/`) or folder (`f`), add new URLs (`a`) with async `yt-dlp` metadata lookup, and trigger on-demand downloads (`d` or `Enter`).
- **Embedded libmpv Playback**: Software-rendered `libmpv` embedded directly inside `vinland-ui` with musical pitch correction (`audio-pitch-correction=yes`).
- **Curated Keymap (Vim + mpv)**: Preserves essential `mpv` seek/speed/volume bindings (`Space`, `h`/`l` & `Left/Right` ±5s, `H`/`L` & `Shift+Left/Right` ±1s, `,`/`.` 1 frame, `[`/`]`, `{`/`}`, `Backspace`, `9`/`0`, `m`) and removes unrelated `mpv` binds (subtitles, shaders, screenshots, tracks, pan/zoom) to keep Vim and bookmark keys conflict-free.
- **Bookmarks & Breath Loop Engine**: Mark A (`i`) and B (`o`), save named bookmarks (`b`) with speed and optional rest interval, toggle single or cycle-all bookmark looping (`t`/`T`), and pause at the start frame for a configurable rest interval (`r`/`R`, default `5s`) so the player can breathe and read the opening tab frame.
- **Context-Aware Help (`F1` / `?`)**: Modal overlay highlighting shortcuts specific to the currently focused pane (`Library`, `Player`, or `Bookmarks`) alongside global playback and navigation keys.
- **Constraints**: Requires `odin`, `libmpv`, `yt-dlp`, `SDL3`, and sibling `../vinland-ui`. Video binaries must stay out of git.

## Brand Commitments

- Name: **TabMaster 2000** (`tabmaster-2000`).
- Aesthetics and visual system preferences delegated by the user to Impeccable + `vinland-ui` Operate mode craft.

## Evidence on Hand

- Reference test video provided by user: `https://www.youtube.com/watch?v=-lYZ1sqtD-Q` ("Undone (The Sweater Song) Weezer Сover / Guitar Tab / Lesson / Tutorial", Egor5287 Archive, 212s).
- Sample starter library in `examples/library.json`.

## Product Principles

1. **Hands on the fretboard, eyes on the tab**: High-contrast legibility from 3 feet away and a 5-second breath pause at loop start so the guitarist resets cleanly without touching the keyboard every rep.
2. **Keyboard-complete, zero mouse dependency**: Every action—library browsing, downloading, seeking, speed stepping, A-B marking, bookmark editing, and help—is reachable from Vim + curated mpv keys.
3. **Git-friendly library, local binaries**: Metadata and practice bookmarks live in clean JSON; downloaded `.mp4` files stay strictly local and git-ignored.
4. **Curated mpv surface**: Keep speed and seek ergonomics guitarists love; strip unused media-player clutter so keys never collide.

## Accessibility & Inclusion

- 100% keyboard operable across all panes and modals with visible focus states and a context-aware `F1` shortcut reference.
- Tabular monospace readouts (`tabular-nums`) for timecodes, speed multipliers, and countdown timers so numbers never jitter during practice.
