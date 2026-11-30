---
version: 1
slug: "src-main-odin"
primary_target: "src/main.odin"
related_targets: []
---

# Surface Brief: TabMaster 2000 Main Workstation (`src/main.odin`)

- **Mode**: Operate
- **Audience & Job**: Guitarists and musicians learning songs from YouTube tab/tutorial videos, operating hands-on with keyboard-only Vim + curated mpv shortcuts in a compact 1/3 monitor vertical split (`540x900`) beside an editor or AI assistant.
- **Constraints**: Native desktop via Odin + vinland-ui + libmpv + yt-dlp; warm studio-charcoal ground with brass fret-marker amber accent (<=10% of viewport); tabular monospace for timecodes/speeds/timers; zero mouse dependency; context-aware F1 help; inward Library drawer (`1` / `Ctrl+b`) so the video and bookmarks claim 100% of the horizontal width.

## Direction contract

- **THESIS**: A compact, 1/3-split guitar practice console where the 16:9 video tab viewport, docked Breath Countdown Strip, Practice Loop Ruler, 2-row transport controls, and scrollable bookmarks list stack vertically at full width, while the Library Browser slides inward as an on-demand drawer (`1` / `Ctrl+b`). Refuses multi-column sprawl and mouse-dependent browser tabs.
- **OWN-WORLD**: Warm studio-charcoal layers (`#0E0F12` shell, `#131519` canvas, `#1A1D23` surface, `#08090B` stage) with crisp `#2A2E37` hairlines, warm parchment `#F2EFE9` ink, brass fret-marker amber `#E59A38` for active loop brackets and focus, emerald `#42B87A` for local disk state, and terracotta-coral `#D96B43` for the between-loop Breath Countdown. Inter for chrome and IBM Plex Mono (`tabular-nums`) for all timecodes, speeds, and keycaps.
- **STORY**: The musician docks TabMaster 2000 in 1/3 of their screen beside Claude Code, toggles the inward Library drawer (`1` / `Ctrl+b`) only to pick or download a YouTube tab video (`Enter`/`d`), steps speed with `[`/`]`, marks A-B loop bounds with `i`/`o`, saves bookmarks with `b` directly under the video, and practices cleanly as the player pauses for a 5-second breath interval on the opening frame between reps.
- **FIRST VIEWPORT**: 40px top bar (logo, `Lib [1] · N` drawer toggle, active folder/title, `F1 Help`). Below: full-width vertical stack — responsive 16:9 Video Stage (`min 220px`, up to `48vh`) -> conditional docked `BREATHE · HANDS READY` banner -> 68px **Practice Loop Ruler** (`ui.canvas` track, bookmark spans, A-B bracket, playhead, coral breath drain bar) -> compact 2-row Transport Deck (Row 1: Play/Pause, -5s/+5s, Loop, Single/Cycle, Mute; Row 2: Speed & Rest steppers) -> flexible full-width **Bookmarks** list (`A [i]`, `B [o]`, `Clr`, `+ [b]`) filling remaining vertical space -> 24px bottom hint/toast bar.
- **FORM**: Candidate 3 (Dimly Lit Practice Studio Console — Warm Studio Charcoal + Brass Fret-Marker Amber + Practice Loop Ruler), `seed:c6ceda9366a345d0`.
- **FINISH**: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance.
