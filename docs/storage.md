# Storage & POSIX XDG Layout

TabMaster 2000 follows the **XDG Base Directory Specification** so your git-tracked practice metadata and your downloaded YouTube video binaries never mix inside a source checkout.

---

## Default Locations

| What | Default Path | Purpose | Git-friendly? |
|---|---|---|---|
| Library & Bookmarks | `~/.config/tabmaster-2000/library.json` | YouTube URLs, folders, last speeds, A-B bookmarks, rest intervals | **Yes** (plain formatted JSON) |
| Video Binaries | `~/.cache/tabmaster-2000/videos/<folder>/<id>.mp4` | Downloaded media fetched on demand via `yt-dlp` | **No** (local cache only) |

A starter example library lives in [`examples/library.json`](../examples/library.json).

---

## Environment Variables & CLI Overrides

Resolution priority (highest first):

### Config Directory (`library.json`)
1. `--config-dir <path>` CLI flag
2. `--data <path>` CLI flag (sets both config & cache dirs — useful for isolated testing)
3. `TABMASTER_CONFIG_DIR` environment variable
4. `$XDG_CONFIG_HOME/tabmaster-2000`
5. `$HOME/.config/tabmaster-2000`

### Cache Directory (`videos/<folder>/<id>.mp4`)
1. `--cache-dir <path>` CLI flag
2. `--data <path>` CLI flag
3. `TABMASTER_CACHE_DIR` environment variable
4. `$XDG_CACHE_HOME/tabmaster-2000`
5. `$HOME/.cache/tabmaster-2000`

### Seeding
Pass `--seed <dir>` alongside `--config-dir` / `--cache-dir` (or `--data`) to copy `<dir>/library.json` and symlink `<dir>/videos` if the target directories are empty.

---

## Tracking `library.json` in Git (Dotfiles Pattern)

Because `~/.config/tabmaster-2000/library.json` contains only text metadata (no `.mp4`/`.mkv`/`.webm` binaries), you can version-control your entire guitar practice library in a dotfiles repo or standalone git repo:

```bash
cd ~/.config/tabmaster-2000
git init -b main
git add library.json
git commit -m "chore: initial tab library"
```

When setting up a new machine, clone `~/.config/tabmaster-2000`, launch `tabmaster-2000`, open the Library drawer (`1`), and press `Enter` or `d` on any video to re-download it into `~/.cache/tabmaster-2000/videos/` on demand.

---

## `library.json` Schema

```json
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
      "last_pos_sec": 0.0,
      "bookmarks": [
        {
          "id": "bm-intro",
          "label": "Intro Arpeggio",
          "start_sec": 4.0,
          "end_sec": 24.0,
          "speed": 0.75,
          "interval_sec": -1.0
        }
      ]
    }
  ]
}
```

- `interval_sec: -1.0` inherits `default_loop_interval_sec` (`5.0s`); any value `>= 0` overrides the rest pause for that specific bookmark.
- `folder` is sanitized to lowercase path-safe slugs (`inbox` by default) and determines `<cache_dir>/videos/<folder>/<id>.mp4`.
