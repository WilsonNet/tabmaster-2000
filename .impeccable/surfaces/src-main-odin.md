---
version: 1
slug: "src-main-odin"
primary_target: "src/main.odin"
related_targets: []
---

# Surface Brief: TabMaster 2000 Main Workstation (`src/main.odin`)

- **Mode**: Operate
- **Audience & Job**: Guitarists and musicians learning songs from YouTube tab/tutorial videos, operating hands-on with keyboard-only Vim + curated mpv shortcuts while holding an instrument.
- **Constraints**: Native desktop via Odin + vinland-ui + libmpv + yt-dlp; warm studio-charcoal ground with brass fret-marker amber accent (<=10% of viewport); tabular monospace for timecodes/speeds/timers; zero mouse dependency; context-aware F1 help.

## Direction contract

- **THESIS**: A distraction-free guitar practice workstation in a dimly lit practice room where the video tab viewport, Practice Loop Ruler with Breath Countdown Strip, and git-tracked bookmark inspector stay readable at three feet without touching a browser or mouse. Refuses bloated media-player chrome and scattered SaaS cards.
- **OWN-WORLD**: Warm studio-charcoal layers (`#0E0F12` shell, `#131519` canvas, `#1A1D23` surface, `#08090B` stage) with crisp `#2A2E37` hairlines, warm parchment `#F2EFE9` ink, brass fret-marker amber `#E59A38` for active loop brackets and focus, emerald `#42B87A` for local disk state, and terracotta-coral `#D96B43` for the between-loop Breath Countdown. Inter for chrome and IBM Plex Mono (`tabular-nums`) for all timecodes, speeds, and keycaps.
- **STORY**: The musician lands on their git-tracked library, picks or downloads a YouTube tab video with `Enter`/`d`, steps speed with `[`/`]`, marks A-B loop bounds with `i`/`o`, saves bookmarks with `b`, and practices cleanly as the player pauses for a 5-second breath interval on the opening frame between reps.
- **FIRST VIEWPORT**: 44px top bar (`TABMASTER 2000`, active video & folder, pane indicator `[1] LIBRARY` / `[2] PLAYER` / `[3] BOOKMARKS`, `[F1] Help`). Below: 3-pane workspace — 280px left Video Browser rail with search/folder filter and local/cloud status dots; center `min-w-0 flex-1` Video Stage (`16:9` embedded libmpv or calm download card) directly above the 84px **Practice Loop Ruler** (`ui.canvas` track, clickable bookmark spans, A-B loop bracket, playhead, and Breath Countdown Strip) and 56px Transport Deck (Play, Seek, Loop/Mode, Speed, Rest Interval); 290px right Bookmarks & Loop Sections inspector; 28px bottom hint bar.
- **FORM**: Candidate 3 (Dimly Lit Practice Studio Console — Warm Studio Charcoal + Brass Fret-Marker Amber + Practice Loop Ruler), `seed:c6ceda9366a345d0`.
- **FINISH**: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance.
