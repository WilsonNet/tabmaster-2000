#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p tmp/seed/videos/weezer

# Generate a deterministic 8s 640x360 synthetic guitar-tab test clip
ffmpeg -y -loglevel error \
  -f lavfi -i "color=c=0x131519:s=640x360:d=8:r=30" \
  -vf "drawbox=x=24:y=40:w=592:h=160:color=0x1a1d23@1:t=fill,drawbox=x=24:y=68:w=592:h=2:color=0x9a9892@0.6:t=fill,drawbox=x=24:y=92:w=592:h=2:color=0x9a9892@0.6:t=fill,drawbox=x=24:y=116:w=592:h=2:color=0x9a9892@0.6:t=fill,drawbox=x=24:y=140:w=592:h=2:color=0x9a9892@0.6:t=fill,drawbox=x=24:y=164:w=592:h=2:color=0x9a9892@0.6:t=fill,drawbox=x=24:y=240:w=220:h=44:color=0xe59a38@0.9:t=fill" \
  -c:v libx264 -pix_fmt yuv420p -t 8 \
  tmp/seed/videos/weezer/-lYZ1sqtD-Q.mp4

cat << 'EOF' > tmp/seed/library.json
{
  "version": 1,
  "default_loop_interval_sec": 5.0,
  "videos": [
    {
      "id": "-lYZ1sqtD-Q",
      "url": "https://www.youtube.com/watch?v=-lYZ1sqtD-Q",
      "title": "Undone (The Sweater Song) Weezer Cover / Guitar Tab",
      "channel": "Egor5287 Archive",
      "duration_sec": 8.0,
      "folder": "weezer",
      "last_speed": 1.0,
      "last_pos_sec": 0.0,
      "bookmarks": [
        {
          "id": "bm-intro",
          "label": "Intro Arpeggio",
          "start_sec": 0.5,
          "end_sec": 3.5,
          "speed": 0.75,
          "interval_sec": 5.0
        },
        {
          "id": "bm-verse",
          "label": "Main Riff & Verse",
          "start_sec": 3.5,
          "end_sec": 7.0,
          "speed": 0.85,
          "interval_sec": 5.0
        }
      ]
    },
    {
      "id": "dQw4w9WgXcQ",
      "url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
      "title": "Cloud Lesson (Not Downloaded Yet)",
      "channel": "Acoustic Lab",
      "duration_sec": 185.0,
      "folder": "acoustic",
      "last_speed": 1.0,
      "last_pos_sec": 0.0,
      "bookmarks": []
    }
  ]
}
EOF
echo "generated tests/e2e/tmp/seed fixture"
