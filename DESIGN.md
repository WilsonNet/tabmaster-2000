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

<!-- impeccable:design-map -->
Name: TabMaster 2000
Colors: primary: accent #e59a38; secondary: breath #d96b43; neutral: canvas #131519; semantic: ok #42b87a
Fonts: Inter (title, body); IBM Plex Mono (label, countdown)
Spacing: xs 4px, sm 8px, md 12px, lg 16px, xl 20px
Radius: sm 4px, md 6px, lg 8px, full 9999px
North Star: "The Practice Studio Console"
Rules:
- The Brass Budget Rule. Brass Fret Amber (`#e59a38`) occupies no more than 10% of the viewport and appears only on primary actions, the active pane indicator, and active loop bounds.
- The Breath Separation Rule. Terracotta Breath Coral (`#d96b43`) is never used for normal playback chrome; its appearance signals exclusively that the loop is pausing for the guitarist to breathe and prepare hands.
- The Tabular Numerals Rule. Every numerical readout that updates over time (playhead, bookmark range, speed multiplier, breath timer, download percentage) uses `font-mono` and `tabular-nums` so digits never shift horizontally during playback.
- The Flat-Console Rule. Persistent workspace panes never cast drop shadows; separation comes from tonal ground shifts and 1px hairlines.
Don't:
- Don't place floating overlays over the lower 25% of the video stage where guitar tabs live.
- Don't dedicate permanent horizontal sidebars in the default 1/3-split view; keep Library as an inward slide-over drawer (`1` / `Ctrl+b`).
- Don't use `ink-dim` darker than `#88857e` on `#1a1d23` or `#0e0f12` grounds.
- Don't hardcode project-relative storage paths in UI copy; display resolved POSIX XDG paths (`~/.config/tabmaster-2000`, `~/.cache/tabmaster-2000`).
- Don't omit keyboard shortcut badges on primary actions or allow mouse-only workflows.
Do:
- Do keep the Breath Countdown banner docked below the video stage so bottom-aligned guitar tablature stays 100% unobstructed.
- Do preserve `1px` hairline rings around focused panes, the inward Library drawer, and active loops rather than adding thick colored side borders.
- Do keep the 2-row Transport Deck and single-row Bookmark items overflow-free down to `440px` split widths.
Full: .impeccable/design-full.md (read a section when you need its detail)
