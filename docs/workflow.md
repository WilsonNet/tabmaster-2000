# Practice Workflow & Split-Screen Layout

TabMaster 2000 is tuned for practicing an instrument while sitting next to an editor or terminal (for example, docked in a **1/3 monitor split** at `540x900` beside Claude Code).

---

## Install

Install the latest prebuilt binary on macOS (Apple Silicon / Intel) or Linux (`x86_64`):

```bash
curl -fsSL https://wilsonnet.github.io/tabmaster-2000/install.sh | sh
tabmaster-2000
```

See the [README](https://github.com/WilsonNet/tabmaster-2000#build-from-source) if you prefer compiling from source.

---

## Layout Modes

1. **Compact 1/3 Split (`< 960px`, default `540x900`):**
   - Full-width `16:9` Video Stage on top
   - Docked **Breath Countdown Banner** (only visible during rest so bottom guitar tabs stay unobstructed)
   - **Practice Loop Ruler** (clickable bookmark spans, A-B bracket, playhead, coral rest drain bar)
   - **2-Row Transport Deck** (Playback + Loop on Row 1; Speed + Rest on Row 2)
   - **Bookmarks List** directly below the controls (press `B` to hide and expand the video stage)
   - **Inward Library Drawer** (`1` or `Ctrl+b`) slides over the left edge only when picking/adding videos

![1/3 Monitor Split Practice Mode](media/split-practice.png)

![Docked Breath Rest Countdown Banner](media/split-breath.png)

![Inward Library Drawer over Video](media/split-library-drawer.png)

2. **Wide Desktop (`>= 960px`):**
   - Full-height `flex-1` Video Stage + single-row Transport Deck on the left
   - Hideable `336px` Bookmarks sidebar on the right (`B` hides it to give the video 100% width)

![Wide Desktop 1280x760 Layout](media/wide-desktop.png)

---

## Recommended Progressive-Speed Practice Loop

1. **Add & cache a lesson (`a`, `Enter`)**: Open the Library drawer with `1`, add a YouTube URL with `a`, assign a folder (e.g. `weezer`), and press `Enter` to download into `~/.cache/tabmaster-2000/videos/` via `yt-dlp`.
2. **Find the exact bar (`h`/`l`, `H`/`L`, `,`/`.`)**: Scrub coarsely with `h`/`l` (`±5s`), zero in with `H`/`L` (`±1s`), or step single frames with `,`/`.` to find the exact bar boundary.
3. **Mark & save a section (`i`, `o`, `b`)**: Set `A` with `i`, `B` with `o`, and save the named bookmark with `b`.
4. **Slow down & save target speed (`[`, `]`, `-`, `=`, `_`, `+`, `s`)**: Drop speed in `10%` (`[`/`]`), `5%` (`-`/`=`), or `1%` (`_`/`+`) steps while keeping musical pitch locked (`audio-pitch-correction=yes`). Once you nail a speed or bump it up, press **`s`** from anywhere in normal mode to save that new speed directly onto your active bookmark in `~/.config/tabmaster-2000/library.json`.
5. **Practice with breath rests (`r` / `R`)**: Every time playback reaches `B`, TabMaster 2000 seeks back to `A`, pauses on the opening tab frame for `5s` (adjustable `0–30s` with `r`/`R`), and counts down before starting the next rep—or press `Space` to start early.
6. **Chain sections (`T`)**: Toggle `Cycle [T]` to walk automatically through every bookmark in the song with each bookmark's saved speed. Reorder bookmarks anytime with `J` / `K` (`Shift+Down` / `Shift+Up`) or the chevron buttons on the selected card to control playthrough order.
