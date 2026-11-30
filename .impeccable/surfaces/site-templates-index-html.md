---
version: 1
slug: "site-templates-index-html"
primary_target: "site/templates/index.html"
related_targets: ["site/styles.css","site/app.js","scripts/build-site.py"]
---

# Surface Brief: TabMaster 2000 Website & Documentation

- **Scope & visitor mode**: Landing showcase (`Persuade` mode) at `index.html`, plus documentation guides (`Read` mode) at `docs/workflow.html`, `docs/shortcuts.html`, and `docs/storage.html`.
- **Audience & job**: Guitarists and instrumentalists who practice along with YouTube tab videos beside an editor or terminal and want instant proof of keyboard-only looping, pitch-locked slowdown, and XDG file hygiene before building or reading the docs.
- **Primary actions**: Watch the real `540x900` 1/3-split demo video, test keycap controls interactively in the studio console, copy the `./build.sh` quickstart command, and navigate to full Workflow / Shortcuts / Storage docs.
- **Constraints**: Inherits DESIGN.md ("The Practice Studio Console") strictly: `#0e0f12`/`#131519`/`#1a1d23` warm studio charcoal, `#08090b` video stage obsidian, `#e59a38` Brass Fret Amber, `#d96b43` Terracotta Breath Coral, `#42b87a` Studio Emerald, Inter + IBM Plex Mono, zero eyebrows/kickers, zero section numbers, zero decorative glow or generic 3-card feature grids.

## Direction contract

- **THESIS**: Present TabMaster 2000 not as a SaaS marketing funnel, but as an operating Practice Studio Console paired side-by-side with its actual `540x900` 1/3-split runtime video feed and clickable keycap workbench. Refuses generic centered hero + badge row + 3 equal cards.
- **OWN-WORLD**: Warm obsidian/charcoal studio console (`#08090b` stage, `#0e0f12` masthead/rails, `#131519` canvas, `#1a1d23` controls) with 1px `#2a2e37` structural borders, Brass Fret Amber (`#e59a38`) reserved for active focus/CTAs/loop span, Terracotta Breath Coral (`#d96b43`) for rest interval bars, Studio Emerald (`#42b87a`) for cached status, and Inter + tabular IBM Plex Mono typography.
- **STORY**: Visitors immediately see the real Weezer guitar tab video playing inside a native `540x900` split beside crisp keycap commands, test `h`/`l`, `[`/`]`, `s`, and `r`/`R` telemetry live, switch through all five real headless captures (`Practice`, `Breath`, `Library`, `F1 Help`, `Wide`), inspect the POSIX XDG file split, copy `./build.sh`, and dive into readable single-source-of-truth docs.
- **FIRST VIEWPORT**: Top studio masthead (`TabMaster 2000` wordmark, anchor nav, Brass `Build & Run` CTA) above an asymmetric two-column studio bench: left column carries the H1 display headline, concrete lead sentence, copyable build command + `Read Documentation` CTA, and an interactive Studio Keycap Console (`[`, `]`, `s`, `h`/`l`, `r`/`R`, `t`); right column frames the real `540x900` playable `<video src="media/demo.mp4">` in an obsidian bezel.
- **FORM**: Surface candidate 4 (Interactive Studio Workbench + Real 1/3-Split Live Bezel + Pane-Tab Screenshot Deck + Read-Mode Doc Rail), seed:8775942d8f295188.
- **FINISH**: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
