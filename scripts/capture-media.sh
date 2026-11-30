#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/build/tabmaster-2000"
CTL="${VUI_CTL:-$ROOT/../vinland-ui/build/vui-ctl}"
PORT="${TM2K_CAPTURE_PORT:-18945}"

CACHE_DIR="${TM2K_CACHE_DIR:-$HOME/.cache/tabmaster-2000}"
REAL_VIDEO="$CACHE_DIR/videos/weezer/-lYZ1sqtD-Q.mp4"

if [ ! -x "$APP" ]; then
  echo "Building tabmaster-2000..."
  (cd "$ROOT" && ./build.sh)
fi

if [ ! -x "$CTL" ]; then
  echo "error: vui-ctl not found at $CTL" >&2
  exit 1
fi

if [ ! -f "$REAL_VIDEO" ]; then
  echo "error: cached demo video not found at $REAL_VIDEO" >&2
  exit 1
fi

WORK_CFG="$(mktemp -d /tmp/tm2k-media-cfg-XXXXXX)"
FRAMES_DIR="$(mktemp -d /tmp/tm2k-media-frames-XXXXXX)"
MEDIA_DIR="$ROOT/docs/media"
mkdir -p "$MEDIA_DIR"

cat > "$WORK_CFG/library.json" <<'JSON'
{
  "version": 1,
  "default_loop_interval_sec": 5.0,
  "videos": [
    {
      "id": "-lYZ1sqtD-Q",
      "url": "https://www.youtube.com/watch?v=-lYZ1sqtD-Q",
      "title": "Undone (The Sweater Song) Weezer Cover / Guitar Tab / Lesson / Tutorial",
      "channel": "Egor5287 Archive",
      "duration_sec": 212.0,
      "folder": "weezer",
      "last_speed": 0.75,
      "last_pos_sec": 12.0,
      "bookmarks": [
        {
          "id": "bm-intro",
          "label": "Intro Arpeggio",
          "start_sec": 4.0,
          "end_sec": 24.0,
          "speed": 0.75,
          "interval_sec": -1.0
        },
        {
          "id": "bm-verse",
          "label": "Main Riff & Verse",
          "start_sec": 24.0,
          "end_sec": 52.0,
          "speed": 0.85,
          "interval_sec": -1.0
        },
        {
          "id": "bm-chorus",
          "label": "Chorus Power Chords",
          "start_sec": 52.0,
          "end_sec": 78.0,
          "speed": 0.90,
          "interval_sec": 6.0
        }
      ]
    },
    {
      "id": "demo-cloud-01",
      "url": "https://www.youtube.com/watch?v=demo-cloud-01",
      "title": "Say It Ain't So - Weezer Guitar Tab & Rhythm Breakdown",
      "channel": "Egor5287 Archive",
      "duration_sec": 258.0,
      "folder": "weezer",
      "last_speed": 0.80,
      "last_pos_sec": 0.0,
      "bookmarks": []
    }
  ]
}
JSON

APP_PID=""
cleanup() {
  if [ -n "$APP_PID" ] && kill -0 "$APP_PID" 2>/dev/null; then
    "$CTL" --port "$PORT" quit >/dev/null 2>&1 || true
    sleep 0.2
    kill "$APP_PID" 2>/dev/null || true
    wait "$APP_PID" 2>/dev/null || true
  fi
  rm -rf "$WORK_CFG" "$FRAMES_DIR"
}
trap cleanup EXIT

VUI_HIDDEN=1 VUI_PORT="$PORT" "$APP" \
  --config-dir "$WORK_CFG" \
  --cache-dir "$CACHE_DIR" >/tmp/tm2k-capture-app.log 2>&1 &
APP_PID=$!

# Poll until control server responds
for _ in $(seq 1 60); do
  if "$CTL" --port "$PORT" info >/dev/null 2>&1; then
    break
  fi
  sleep 0.1
done

# Wait for mpv first decoded frame
for _ in $(seq 1 80); do
  if "$CTL" --port "$PORT" raw '{"cmd":"state"}' | grep -q '"has_video_frame":true'; then
    break
  fi
  sleep 0.1
done

# Helper for frame stepping capture
FRAME_IDX=0
snap() {
  local count="${1:-1}"
  local pause="${2:-0.05}"
  for _ in $(seq 1 "$count"); do
    FRAME_IDX=$((FRAME_IDX + 1))
    printf -v fname "%s/frame_%04d.png" "$FRAMES_DIR" "$FRAME_IDX"
    "$CTL" --port "$PORT" screenshot "$fname" >/dev/null
    sleep "$pause"
  done
}

# 1. Establish 540x900 1/3 split & activate Intro Arpeggio bookmark
"$CTL" --port "$PORT" resize 540 900 >/dev/null
"$CTL" --port "$PORT" click-text "Intro Arpeggio" >/dev/null
"$CTL" --port "$PORT" raw '{"cmd":"set-pos","sec":"14.5"}' >/dev/null
"$CTL" --port "$PORT" wait 12 >/dev/null
"$CTL" --port "$PORT" screenshot "$MEDIA_DIR/split-practice.png" >/dev/null

# 2. Breath Countdown Banner docked below unobstructed tab frame
"$CTL" --port "$PORT" raw '{"cmd":"set-pos","sec":"12.0"}' >/dev/null
"$CTL" --port "$PORT" raw '{"cmd":"trigger-breath"}' >/dev/null
"$CTL" --port "$PORT" wait 5 >/dev/null
"$CTL" --port "$PORT" screenshot "$MEDIA_DIR/split-breath.png" >/dev/null
"$CTL" --port "$PORT" key space >/dev/null
"$CTL" --port "$PORT" wait 4 >/dev/null

# 3. Inward Library drawer over the video stage
"$CTL" --port "$PORT" type "1" >/dev/null
"$CTL" --port "$PORT" wait 5 >/dev/null
"$CTL" --port "$PORT" screenshot "$MEDIA_DIR/split-library-drawer.png" >/dev/null
"$CTL" --port "$PORT" type "1" >/dev/null
"$CTL" --port "$PORT" wait 4 >/dev/null

# 4. Context-aware F1 help overlay (Bookmarks context)
"$CTL" --port "$PORT" type "3" >/dev/null
"$CTL" --port "$PORT" key f1 >/dev/null
"$CTL" --port "$PORT" wait 4 >/dev/null
"$CTL" --port "$PORT" screenshot "$MEDIA_DIR/split-help.png" >/dev/null
"$CTL" --port "$PORT" key escape >/dev/null
"$CTL" --port "$PORT" wait 4 >/dev/null

# 5. Wide desktop 1280x760 mode with right Bookmarks rail (active playback)
"$CTL" --port "$PORT" resize 1280 760 >/dev/null
"$CTL" --port "$PORT" click-text "Main Riff & Verse" >/dev/null
"$CTL" --port "$PORT" raw '{"cmd":"set-pos","sec":"28.0"}' >/dev/null
"$CTL" --port "$PORT" wait 10 >/dev/null
"$CTL" --port "$PORT" screenshot "$MEDIA_DIR/wide-desktop.png" >/dev/null

# 6. Scripted 540x900 real demo video (~10s @ 10fps -> 24fps mp4)
"$CTL" --port "$PORT" resize 540 900 >/dev/null
"$CTL" --port "$PORT" type "2" >/dev/null
"$CTL" --port "$PORT" click-text "Intro Arpeggio" >/dev/null
"$CTL" --port "$PORT" raw '{"cmd":"set-pos","sec":"10.0"}' >/dev/null
"$CTL" --port "$PORT" wait 8 >/dev/null
# Ensure active playback (not breathing) at start of clip
if "$CTL" --port "$PORT" raw '{"cmd":"state"}' | grep -q '"loop_phase":"Breathing"'; then
  "$CTL" --port "$PORT" key space >/dev/null
  "$CTL" --port "$PORT" wait 3 >/dev/null
fi

# Phase 1: Real guitar tab playback (18 frames ~1.8s)
snap 18 0.08

# Phase 2: Slow down with [ and save speed onto active bookmark with s (20 frames ~2.0s)
"$CTL" --port "$PORT" type "[" >/dev/null
snap 4 0.06
"$CTL" --port "$PORT" type "[" >/dev/null
snap 4 0.06
"$CTL" --port "$PORT" type "s" >/dev/null
snap 14 0.08

# Phase 3: Trigger Breath Countdown & capture live timer ticking down (26 frames ~2.6s)
"$CTL" --port "$PORT" raw '{"cmd":"set-pos","sec":"12.0"}' >/dev/null
"$CTL" --port "$PORT" raw '{"cmd":"trigger-breath"}' >/dev/null
snap 26 0.10

# Phase 4: Skip breath with Space, resume & slide Library drawer open briefly (20 frames ~2.0s)
"$CTL" --port "$PORT" key space >/dev/null
snap 8 0.06
"$CTL" --port "$PORT" type "1" >/dev/null
snap 14 0.08
"$CTL" --port "$PORT" type "1" >/dev/null
snap 4 0.06

# Phase 5: Open context help F1 & finish cleanly (22 frames ~2.2s)
"$CTL" --port "$PORT" key f1 >/dev/null
snap 14 0.08
"$CTL" --port "$PORT" key escape >/dev/null
snap 8 0.06

ffmpeg -y -loglevel error -framerate 10 -i "$FRAMES_DIR/frame_%04d.png" \
  -vf "scale=540:900:flags=lanczos,fps=24" \
  -c:v libx264 -preset slow -crf 24 -pix_fmt yuv420p -movflags +faststart \
  "$MEDIA_DIR/demo.mp4"

cp "$MEDIA_DIR/split-practice.png" "$MEDIA_DIR/demo-poster.png"

ls -lh "$MEDIA_DIR"
