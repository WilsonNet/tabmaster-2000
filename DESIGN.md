---
name: TabMaster 2000
description: Dimly lit practice studio console for keyboard-driven YouTube guitar tab learning.
colors:
  accent: "#e59a38"
  accent-hi: "#f2ae52"
  accent-soft: "#2d2315"
  breath: "#d96b43"
  ok: "#42b87a"
  shell: "#0e0f12"
  canvas: "#131519"
  surface: "#1a1d23"
  surface-hi: "#242830"
  stage: "#08090b"
  border: "#2a2e37"
  ink: "#f2efe9"
  ink-muted: "#9a9892"
  ink-dim: "#88857e"
typography:
  title:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "1rem"
    fontWeight: 600
    lineHeight: 1.35
    letterSpacing: "0em"
  body:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "0.8125rem"
    fontWeight: 500
    lineHeight: 1.45
    letterSpacing: "0em"
  label:
    fontFamily: "IBM Plex Mono, monospace"
    fontSize: "0.6875rem"
    fontWeight: 500
    lineHeight: 1.3
    letterSpacing: "0.02em"
  countdown:
    fontFamily: "IBM Plex Mono, monospace"
    fontSize: "1.25rem"
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: "0em"
rounded:
  sm: "4px"
  md: "6px"
  lg: "8px"
  full: "9999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
components:
  button-primary:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.shell}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    padding: "6px 12px"
  button-primary-hover:
    backgroundColor: "{colors.accent-hi}"
  button-surface:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink-muted}"
    typography: "{typography.label}"
    rounded: "{rounded.sm}"
    padding: "6px 8px"
  pane-pill-active:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.shell}"
    typography: "{typography.label}"
    rounded: "{rounded.sm}"
    padding: "4px 8px"
  bookmark-card:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    padding: "10px"
  bookmark-card-looping:
    backgroundColor: "{colors.accent-soft}"
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    padding: "10px"
  input-field:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    padding: "0 12px"
    height: "36px"
---

# Design System: TabMaster 2000

## Overview

**Creative North Star: "The Practice Studio Console"**

TabMaster 2000 is built for a musician sitting in a dimly lit room with a guitar across their lap and the monitor two to three feet away. Every surface prioritizes immediate scanability, non-jittering numerical precision, and zero visual competition with the white-on-black guitar tablature rendered inside the video stage.

Rather than cold SaaS slate or decorative glass effects, the interface layers warm studio-charcoal tones separated by crisp 1px hairlines, keeping the video stage in deep obsidian (`#08090b`) and reserving warm brass fret-marker amber (`#e59a38`) strictly for the active pane, active A-B loop span, and primary action triggers.

**Key Characteristics:**
- Warm studio-charcoal tonal hierarchy with 1px structural borders and zero decorative shadows at rest.
- Tabular monospace telemetry (`IBM Plex Mono`) for every timecode, speed multiplier, keycap hint, and breath rest countdown.
- Non-occluding docked Breath Countdown Strip (`#d96b43`) so the opening tab frame stays 100% readable while resting between loop reps.

## Colors

A restrained dark studio palette tinted slightly warm so parchment ink and brass amber stay legible at three feet without glare.

### Primary
- **Brass Fret Amber** (`#e59a38`): Active pane pill, primary call-to-action buttons, active A-B loop range brackets, playhead center dot, and keycap highlights inside help overlays.
- **Brass Hover Amber** (`#f2ae52`): Hover state for primary brass action buttons.
- **Warm Amber Wash** (`#2d2315`): Tinted background for the currently looping bookmark card, active A-B range pill, and active `yt-dlp` progress badge.

### Secondary
- **Terracotta Breath Coral** (`#d96b43`): Dedicated to the between-loop Breath Rest Countdown timer, progress bar, banner pulse dot, and error/destructive alerts.
- **Studio Emerald** (`#42b87a`): Solid status indicator dot for videos cached locally on disk.

### Neutral
- **Studio Obsidian Stage** (`#08090b`): Video stage backdrop so 16:9 letterboxed frames sit seamlessly.
- **Console Shell** (`#0e0f12`): Top header bar, left library rail, transport deck, breath banner, and bottom status bar.
- **Workspace Canvas** (`#131519`): Main background, modal sheet surface, and right bookmarks inspector ground.
- **Elevated Surface** (`#1a1d23`): Cards, secondary transport controls, loop ruler container, and text input fields.
- **Interactive Surface** (`#242830`): Hover fill, active folder chips, and modal dismiss buttons.
- **Hairline Border** (`#2a2e37`): Structural 1px dividers and button/card outlines.
- **Warm Parchment Ink** (`#f2efe9`): Primary headings, video titles, active timecodes, and primary copy.
- **Muted Chalk** (`#9a9892`): Secondary metadata, inactive controls, and footer shortcut hints.
- **Dim Chalk** (`#88857e`): Auxiliary path labels, placeholder hints, and right-aligned engine status (`>= 4.5:1` contrast).

### Named Rules
**The Brass Budget Rule.** Brass Fret Amber (`#e59a38`) occupies no more than 10% of the viewport and appears only on primary actions, the active pane indicator, and active loop bounds.

**The Breath Separation Rule.** Terracotta Breath Coral (`#d96b43`) is never used for normal playback chrome; its appearance signals exclusively that the loop is pausing for the guitarist to breathe and prepare hands.

## Typography

**Display & UI Font:** `Inter` (with `system-ui, sans-serif` fallback)
**Label & Telemetry Font:** `IBM Plex Mono` (with `monospace` fallback)

**Character:** Compact Operate-mode sans (`13px–16px`) keeps titles and controls scannable without decorative display sizing, while `IBM Plex Mono` with `tabular-nums` locks column widths across live timestamps (`00:26.0 / 03:31`), speeds (`0.75x`), and rest countdowns (`4.7s`).

### Hierarchy
- **Countdown** (`700`, `20px`, `1.1`): Docked Breath Rest timer readout (`4.7s`).
- **Title** (`600`, `16px`, `1.35`): Modal headers and stage download card song title.
- **Body** (`500`, `13px`, `1.45`): Library rows, bookmark labels, and descriptive copy.
- **Label** (`500`, `11px`, `1.3`, `0.02em`): Keycaps, folder pills, transport controls, and rail footer hints.

### Named Rules
**The Tabular Numerals Rule.** Every numerical readout that updates over time (playhead, bookmark range, speed multiplier, breath timer, download percentage) uses `font-mono` and `tabular-nums` so digits never shift horizontally during playback.

## Layout

A fixed-viewport three-pane desktop shell (`min_size: 960x620`, default `1360x840`, verified at `1024x700` and `1440x900`) anchored by a `44px` top bar and `28px` status strip.

- **Left Rail (Library Browser):** `216px` below `xl` (`1280px`), `276px` at `xl+`; contains header, inline `/` search bar, folder filter chips, scrollable video list, and compact key hint footer.
- **Center Column (Player Stage):** `min-w-0 flex-1` vertical stack holding the flexible `16:9` video stage, conditional docked Breath Countdown banner (`~48px` only while breathing), `84px` Practice Loop Ruler (`ui.canvas`), and `52px` single-row Transport Deck.
- **Right Rail (Bookmarks Inspector):** `244px` below `xl`, `288px` at `xl+`; contains header, A/B quick-marker strip, scrollable bookmark cards, and key hint footer.

## Elevation & Depth

Surfaces rely on tonal stepping (`#08090b` -> `#0e0f12` -> `#131519` -> `#1a1d23` -> `#242830`) and `1px` `#2a2e37` hairlines rather than drop shadows. Only modal overlays (`F1 Help`, `Add YouTube Video`, `Save Practice Bookmark`) cast a soft shadow over a `75%` black scrim.

### Named Rules
**The Flat-Console Rule.** Persistent workspace panes never cast drop shadows; separation comes from tonal ground shifts and 1px hairlines.

## Shapes

Controlled, sharp-edged studio hardware geometry: `4px` (`sm`) on keycaps, folder chips, and transport pills; `6px` (`md`) on primary buttons, input fields, and bookmark cards; `8px` (`lg`) on stage state cards and modal dialogs; `9999px` (`full`) reserved exclusively for status indicator dots (`8px` / `6px`) and the timeline playhead knob.

## Components

### Buttons
- **Shape:** `6px` (`md`) on primary CTAs, `4px` (`sm`) on transport and rail controls.
- **Primary:** Brass Fret Amber (`#e59a38`) fill with Console Shell (`#0e0f12`) bold monospace text; shifts to `#f2ae52` on hover.
- **Secondary / Surface:** Elevated Surface (`#1a1d23`) fill with `1px` `#2a2e37` ring and `#9a9892` text, brightening to `#f2efe9` on hover.

### Bookmark Cards
- **Resting:** `#1a1d23` surface with `1px` `#2a2e37` border, title truncated on row 1, `MM:SS–MM:SS` range plus speed (`0.75x`) and rest (`5s`) badges on row 2.
- **Active Loop:** `#2d2315` warm amber wash with `1px` `#e59a38` ring and `LOOP` pill badge.

### Inputs / Fields
- **Style:** `36px` height, `#1a1d23` fill, `6px` radius, `1px` `#2a2e37` ring shifting to `#e59a38` on focus, `#88857e` placeholder text.

### Practice Loop Ruler (Signature Component)
- **Structure:** `52px`-tall SDF `ui.canvas` inside an `84px` bar directly under the video stage (and below the docked Breath Banner when resting). Draws three parallel tracks: saved bookmark spans (top, `12px`), scrub bar with highlighted A-B bracket caps and playhead needle (middle, `10px`), and live Breath Countdown drain bar (bottom, `4px`).

## Do's and Don'ts

### Do:
- **Do** keep the Breath Countdown banner docked below the video stage so bottom-aligned guitar tablature stays 100% unobstructed.
- **Do** preserve `1px` hairline rings around focused panes and active loops rather than adding thick colored side borders.
- **Do** keep every transport control (`Play`, `-5s/+5s`, `Loop`, `Single/Cycle`, `Speed`, `Rest`, `Mute`) on a single row at `1024px+`.

### Don't:
- **Don't** place floating overlays over the lower 25% of the video stage where guitar tabs live.
- **Don't** use `ink-dim` darker than `#88857e` on `#1a1d23` or `#0e0f12` grounds.
- **Don't** omit keyboard shortcut badges on primary actions or allow mouse-only workflows.
