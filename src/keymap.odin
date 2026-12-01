package tabmaster

import "core:fmt"
import "core:math"
import "core:strconv"
import "core:strings"
import "core:unicode/utf8"
import sdl "vendor:sdl3"
import ui "vinland:vui"
import "vinland:vui/app"

Shortcut_Scope :: enum {
	Global,
	Playback,
	Library,
	Player,
	Bookmarks,
}

Shortcut_Doc :: struct {
	keys:  string,
	desc:  string,
	scope: Shortcut_Scope,
}

// Single source of truth for the F1 Context-Aware Help overlay.
SHORTCUT_DOCS := [?]Shortcut_Doc{
	// Library context
	{keys = "j / k", desc = "Next / previous video in library", scope = .Library},
	{keys = "g / G", desc = "Jump to top / bottom of library", scope = .Library},
	{keys = "Enter", desc = "Play selected video (auto-downloads if missing)", scope = .Library},
	{keys = "d", desc = "Download selected video via yt-dlp", scope = .Library},
	{keys = "f", desc = "Cycle folder filter (All / folders)", scope = .Library},
	{keys = "/", desc = "Search videos by title, channel, or folder", scope = .Library},
	{keys = "a", desc = "Add a new YouTube URL to library", scope = .Library},
	{keys = "x", desc = "Remove selected video from library list", scope = .Library},

	// Player context
	{keys = "i / o", desc = "Set Loop In (A) / Loop Out (B) at playhead", scope = .Player},
	{keys = "b", desc = "Save current A-B loop as a named bookmark", scope = .Player},
	{keys = "t / T", desc = "Toggle loop ON/OFF · Toggle Single / Cycle All", scope = .Player},
	{keys = "c", desc = "Clear active A-B loop markers", scope = .Player},
	{keys = "r / R", desc = "Decrease / increase breath rest interval (0-30s)", scope = .Player},
	{keys = "n / p", desc = "Jump to next / previous bookmark & loop", scope = .Player},
	{keys = "s", desc = "Save current speed to active bookmark", scope = .Player},
	{keys = "Up / Dn", desc = "Big seek +30s / -30s", scope = .Player},

	// Bookmarks context
	{keys = "j / k", desc = "Next / previous bookmark", scope = .Bookmarks},
	{keys = "J / K · Shift+Up/Dn", desc = "Move selected bookmark down / up", scope = .Bookmarks},
	{keys = "g / G", desc = "Jump to first / last bookmark", scope = .Bookmarks},
	{keys = "Enter", desc = "Jump to bookmark, apply speed & start loop", scope = .Bookmarks},
	{keys = "e", desc = "Edit bookmark label, speed, or rest interval", scope = .Bookmarks},
	{keys = "s", desc = "Save current playback speed onto bookmark", scope = .Bookmarks},
	{keys = "b", desc = "Save current A-B range as new bookmark", scope = .Bookmarks},
	{keys = "x", desc = "Delete selected bookmark", scope = .Bookmarks},

	// Curated mpv Playback & Speed (always active in normal mode)
	{keys = "Space", desc = "Play / pause (or skip active Breath countdown)", scope = .Playback},
	{keys = "h / l · <- / ->", desc = "Seek -5s / +5s", scope = .Playback},
	{keys = "H / L · Shift+<-/->", desc = "Fine seek -1s / +1s", scope = .Playback},
	{keys = ", / .", desc = "Step backward / forward 1 frame", scope = .Playback},
	{keys = "[ / ]", desc = "Speed -10% / +10% (pitch-locked)", scope = .Playback},
	{keys = "- / =", desc = "Fine speed -5% / +5%", scope = .Playback},
	{keys = "_ / + · Shift -/=", desc = "Micro speed -1% / +1%", scope = .Playback},
	{keys = "{ / }", desc = "Halve / double playback speed", scope = .Playback},
	{keys = "Bksp", desc = "Reset playback speed to 1.00x", scope = .Playback},
	{keys = "9 / 0 / m", desc = "Volume down / up / mute", scope = .Playback},

	// Global Vim navigation
	{keys = "1 / Ctrl+b", desc = "Toggle inward Library drawer over video", scope = .Global},
	{keys = "B", desc = "Show / hide Bookmarks panel", scope = .Global},
	{keys = "2 / 3", desc = "Focus Player / Bookmarks pane", scope = .Global},
	{keys = "Ctrl+h / l", desc = "Cycle focus (or Tab)", scope = .Global},
	{keys = "F1 / ?", desc = "Toggle this context-aware shortcut help", scope = .Global},
	{keys = "Esc / q", desc = "Close drawer/overlay or quit TabMaster 2000", scope = .Global},
}

pane_scope :: proc(p: Pane) -> Shortcut_Scope {
	switch p {
	case .Library:
		return .Library
	case .Player:
		return .Player
	case .Bookmarks:
		return .Bookmarks
	}
	return .Player
}

pane_label :: proc(p: Pane) -> string {
	switch p {
	case .Library:
		return "LIBRARY"
	case .Player:
		return "PLAYER"
	case .Bookmarks:
		return "BOOKMARKS"
	}
	return "PLAYER"
}

shortcuts_for_scope :: proc(scope: Shortcut_Scope, allocator := context.temp_allocator) -> []Shortcut_Doc {
	out := make([dynamic]Shortcut_Doc, allocator)
	for doc in SHORTCUT_DOCS {
		if doc.scope == scope {
			append(&out, doc)
		}
	}
	return out[:]
}

open_add_url_modal :: proc() {
	s.modal = .Add_Url
	s.want_modal_focus = true
	s.modal_err = ""
	set_text_buf(&s.url_buf, "")
	default_folder := s.folder_filter != "" ? s.folder_filter : "inbox"
	set_text_buf(&s.folder_buf, default_folder)
}

open_save_bookmark_modal :: proc(edit_idx: int = -1) {
	v := active_video_ptr()
	if v == nil {
		set_toast("Select a video before saving a bookmark", true)
		return
	}
	s.bm_editing_idx = edit_idx
	s.modal_err = ""
	if edit_idx >= 0 && edit_idx < len(v.bookmarks) {
		bm := v.bookmarks[edit_idx]
		set_text_buf(&s.bm_label_buf, bm.label)
		set_text_buf(&s.bm_speed_buf, fmt.tprintf("%.2f", bm.speed > 0 ? bm.speed : s.player.speed))
		iv := bm.interval_sec >= 0 ? bm.interval_sec : s.player.loop.rest_interval_sec
		set_text_buf(&s.bm_interval_buf, fmt.tprintf("%.1f", iv))
		s.bm_pending_a = bm.start_sec
		s.bm_pending_b = bm.end_sec
	} else {
		a_sec := s.player.loop.has_a ? s.player.loop.a_sec : max(0.0, s.player.pos_sec)
		b_sec := s.player.loop.has_b ? s.player.loop.b_sec : a_sec + 12.0
		if s.player.duration_sec > 0 && b_sec > s.player.duration_sec {
			b_sec = s.player.duration_sec
		}
		if b_sec <= a_sec + 0.2 {
			b_sec = a_sec + 8.0
		}
		s.bm_pending_a = a_sec
		s.bm_pending_b = b_sec
		set_text_buf(&s.bm_label_buf, fmt.tprintf("Section %d", len(v.bookmarks) + 1))
		set_text_buf(&s.bm_speed_buf, fmt.tprintf("%.2f", s.player.speed))
		set_text_buf(&s.bm_interval_buf, fmt.tprintf("%.1f", s.player.loop.rest_interval_sec))
	}
	s.modal = .Bookmark_Edit
	s.want_modal_focus = true
}

commit_add_url_modal :: proc() {
	raw_url := strings.trim_space(string(s.url_buf[:]))
	if raw_url == "" {
		s.modal_err = "Paste or type a YouTube URL first"
		return
	}
	folder := strings.trim_space(string(s.folder_buf[:]))
	if folder == "" {
		folder = "inbox"
	}
	clean_folder := sanitize_folder(folder, context.temp_allocator)
	vid_id, _ := extract_youtube_id(raw_url)
	defer delete(vid_id)

	// Add immediately so the library updates synchronously, then enrich metadata via yt-dlp
	if existing := library_find_video_idx(&s.lib, vid_id); existing < 0 {
		item := Video_Item{
			id         = strings.clone(vid_id),
			url        = strings.clone(raw_url),
			title      = strings.clone(fmt.tprintf("YouTube %s", vid_id)),
			channel    = strings.clone("Fetching metadata..."),
			folder     = strings.clone(clean_folder),
			last_speed = 1.0,
		}
		append(&s.lib.videos, item)
		delete(s.playing_vid_id)
		s.playing_vid_id = strings.clone(item.id)
		s.folder_filter = ""
		clear(&s.search_buf)
		s.selected_vid_idx = len(s.lib.videos) - 1
		save_lib()
	}

	_ = yt_start_add_url(&s.yt, raw_url, clean_folder)
	s.modal = .None
	set_toast(fmt.tprintf("Added %s · fetching title via yt-dlp...", vid_id))
}

commit_bookmark_modal :: proc() {
	v := active_video_ptr()
	if v == nil {
		s.modal = .None
		return
	}
	label := strings.trim_space(string(s.bm_label_buf[:]))
	if label == "" {
		label = fmt.tprintf("Section %d", len(v.bookmarks) + 1)
	}
	spd, spd_ok := strconv.parse_f64(strings.trim_space(string(s.bm_speed_buf[:])))
	if !spd_ok || spd < 0.25 || spd > 2.0 {
		spd = s.player.speed
	}
	iv, iv_ok := strconv.parse_f64(strings.trim_space(string(s.bm_interval_buf[:])))
	if !iv_ok || iv < 0 {
		iv = s.player.loop.rest_interval_sec
	}
	iv = clamp(iv, 0.0, 30.0)

	if s.bm_editing_idx >= 0 && s.bm_editing_idx < len(v.bookmarks) {
		bm := &v.bookmarks[s.bm_editing_idx]
		delete(bm.label)
		bm.label = strings.clone(label)
		bm.speed = spd
		bm.interval_sec = iv
		if s.player.loop.active_bookmark_idx == s.bm_editing_idx {
			s.player.loop.rest_interval_sec = iv
		}
		set_toast(fmt.tprintf("Updated bookmark '%s'", bm.label))
	} else {
		bm := Bookmark{
			id           = fmt.aprintf("bm-%d-%d", len(v.bookmarks) + 1, int(s.bm_pending_a * 10)),
			label        = strings.clone(label),
			start_sec    = s.bm_pending_a,
			end_sec      = s.bm_pending_b,
			speed        = spd,
			interval_sec = iv,
		}
		append(&v.bookmarks, bm)
		new_idx := len(v.bookmarks) - 1
		s.selected_bm_idx = new_idx
		act := loop_arm_bookmark(&s.player.loop, new_idx, bm, s.lib.default_loop_interval_sec)
		player_apply_loop_actions(&s.player, act)
		set_toast(fmt.tprintf("Saved bookmark '%s' (%s - %s)", bm.label, format_time(bm.start_sec), format_time(bm.end_sec)))
	}
	save_lib()
	s.modal = .None
}

activate_bookmark :: proc(idx: int) {
	v := active_video_ptr()
	if v == nil || idx < 0 || idx >= len(v.bookmarks) {
		return
	}
	s.selected_bm_idx = idx
	bm := v.bookmarks[idx]
	act := loop_arm_bookmark(&s.player.loop, idx, bm, s.lib.default_loop_interval_sec)
	player_apply_loop_actions(&s.player, act)
	set_toast(fmt.tprintf("Looping '%s' (%.2fx, rest %.0fs)", bm.label, s.player.speed, s.player.loop.rest_interval_sec))
}

step_bookmark :: proc(delta: int) {
	bms := active_bookmarks()
	if len(bms) == 0 {
		set_toast("No bookmarks on this video yet — press [b] to save one")
		return
	}
	cur := s.player.loop.active_bookmark_idx
	if cur < 0 || cur >= len(bms) {
		cur = clamp(s.selected_bm_idx, 0, len(bms) - 1)
	} else {
		cur = (cur + delta + len(bms)) % len(bms)
	}
	activate_bookmark(cur)
}

move_bookmark :: proc(idx: int, delta: int) {
	v := active_video_ptr()
	if v == nil || len(v.bookmarks) < 2 {
		return
	}
	clamped := clamp(idx, 0, len(v.bookmarks) - 1)
	new_idx, moved := bookmarks_reorder(v.bookmarks[:], clamped, delta, &s.player.loop.active_bookmark_idx)
	if !moved {
		return
	}
	s.selected_bm_idx = new_idx
	save_lib()
	set_toast(fmt.tprintf("Moved '%s' to #%d", v.bookmarks[new_idx].label, new_idx + 1))
}

cycle_folder_filter :: proc() {
	folders := library_folders(&s.lib, context.temp_allocator)
	if len(folders) == 0 {
		s.folder_filter = ""
		return
	}
	if s.folder_filter == "" {
		s.folder_filter = strings.clone(folders[0])
	} else {
		found := -1
		for f, i in folders {
			if f == s.folder_filter {
				found = i
				break
			}
		}
		delete(s.folder_filter)
		if found >= 0 && found + 1 < len(folders) {
			s.folder_filter = strings.clone(folders[found + 1])
		} else {
			s.folder_filter = ""
		}
	}
	s.selected_vid_idx = 0
	label := s.folder_filter == "" ? "All folders" : s.folder_filter
	set_toast(fmt.tprintf("Folder filter: %s", label))
}

adjust_rest_interval :: proc(delta: f64) {
	nv := clamp(s.player.loop.rest_interval_sec + delta, 0.0, 30.0)
	s.player.loop.rest_interval_sec = nv
	s.lib.default_loop_interval_sec = nv
	if v := active_video_ptr(); v != nil {
		idx := s.player.loop.active_bookmark_idx
		if idx >= 0 && idx < len(v.bookmarks) {
			v.bookmarks[idx].interval_sec = nv
		}
	}
	save_lib()
	set_toast(fmt.tprintf("Breath rest interval: %.0fs", nv))
}

adjust_speed :: proc(delta: f64) {
	spd := step_speed(s.player.speed, delta)
	player_set_speed(&s.player, spd)
	if v := active_video_ptr(); v != nil {
		v.last_speed = spd
		save_lib()
	}
	pct := int(math.round(delta * 100.0))
	msg := pct > 0 ? fmt.tprintf("Speed %.2fx (+%d%%)", spd, pct) : fmt.tprintf("Speed %.2fx (%d%%)", spd, pct)
	set_toast(msg)
}

reset_speed :: proc() {
	player_set_speed(&s.player, 1.0)
	if v := active_video_ptr(); v != nil {
		v.last_speed = 1.0
		save_lib()
	}
	set_toast("Speed reset to 1.00x")
}

cycle_pane :: proc(dir: int) {
	if !s.library_open {
		if !s.bookmarks_open {
			s.pane = .Player
			return
		}
		s.pane = s.pane == .Bookmarks ? .Player : .Bookmarks
		return
	}
	if !s.bookmarks_open {
		s.pane = s.pane == .Library ? .Player : .Library
		return
	}
	order := [?]Pane{.Library, .Player, .Bookmarks}
	cur := 0
	for p, i in order {
		if p == s.pane {
			cur = i
			break
		}
	}
	s.pane = order[(cur + dir + len(order)) % len(order)]
}

// Handles action by printable rune (from SDL KEY_DOWN or synthetic vui-ctl text).
handle_action_rune :: proc(a: ^app.App, r: rune) -> bool {
	if s.modal == .Help {
		if r == '?' {
			s.modal = .None
			return true
		}
		if r == 'q' {
			s.modal = .None
			return true
		}
		return false
	}
	if s.modal != .None {
		return false
	}

	// Global shortcuts
	switch r {
	case '?':
		s.modal = .Help
		return true
	case '1':
		set_library_open(!s.library_open)
		return true
	case '2':
		set_library_open(false)
		s.pane = .Player
		return true
	case '3':
		set_library_open(false)
		s.bookmarks_open = true
		s.pane = .Bookmarks
		return true
	case 'B':
		set_bookmarks_open(!s.bookmarks_open)
		set_toast(s.bookmarks_open ? "Bookmarks shown" : "Bookmarks hidden")
		return true
	case '/':
		set_library_open(true)
		s.search_active = true
		s.want_modal_focus = true
		return true
	case 'a':
		open_add_url_modal()
		return true
	case 'q':
		a.running = false
		return true
	}

	// Curated mpv seek/speed/volume/frame shortcuts (always active in normal mode)
	switch r {
	case 'h':
		player_seek_rel(&s.player, -5.0)
		set_toast("Seek -5s")
		return true
	case 'l':
		player_seek_rel(&s.player, 5.0)
		set_toast("Seek +5s")
		return true
	case 'H':
		player_seek_rel(&s.player, -1.0)
		set_toast("Seek -1s")
		return true
	case 'L':
		player_seek_rel(&s.player, 1.0)
		set_toast("Seek +1s")
		return true
	case '[':
		adjust_speed(-0.10)
		return true
	case ']':
		adjust_speed(0.10)
		return true
	case '-':
		adjust_speed(-0.05)
		return true
	case '=':
		adjust_speed(0.05)
		return true
	case '_':
		adjust_speed(-0.01)
		return true
	case '+':
		adjust_speed(0.01)
		return true
	case '{':
		player_set_speed(&s.player, s.player.speed * 0.5)
		if v := active_video_ptr(); v != nil {
			v.last_speed = s.player.speed
			save_lib()
		}
		set_toast(fmt.tprintf("Speed %.2fx", s.player.speed))
		return true
	case '}':
		player_set_speed(&s.player, s.player.speed * 2.0)
		if v := active_video_ptr(); v != nil {
			v.last_speed = s.player.speed
			save_lib()
		}
		set_toast(fmt.tprintf("Speed %.2fx", s.player.speed))
		return true
	case ',':
		player_frame_step(&s.player, false)
		set_toast("Frame -1")
		return true
	case '.':
		player_frame_step(&s.player, true)
		set_toast("Frame +1")
		return true
	case '9':
		player_adjust_volume(&s.player, -5)
		set_toast(fmt.tprintf("Volume %.0f%%", s.player.volume))
		return true
	case '0':
		player_adjust_volume(&s.player, 5)
		set_toast(fmt.tprintf("Volume %.0f%%", s.player.volume))
		return true
	case 'm':
		player_toggle_mute(&s.player)
		set_toast(s.player.muted ? "Muted" : "Unmuted")
		return true
	}

	// Bookmark & Loop shortcuts (always active in normal mode where non-colliding)
	switch r {
	case 'i':
		loop_set_a(&s.player.loop, s.player.pos_sec)
		set_toast(fmt.tprintf("Loop A set at %s", format_time(s.player.loop.a_sec, true)))
		return true
	case 'o':
		loop_set_b(&s.player.loop, s.player.pos_sec)
		set_toast(fmt.tprintf("Loop B set at %s · Loop ON", format_time(s.player.loop.b_sec, true)))
		return true
	case 'b':
		open_save_bookmark_modal(-1)
		return true
	case 't':
		if loop_toggle(&s.player.loop) {
			set_toast(s.player.loop.enabled ? "Loop ON" : "Loop OFF")
		} else {
			set_toast("Set A [i] and B [o] (or pick a bookmark) first", true)
		}
		return true
	case 'T':
		s.player.loop.mode = s.player.loop.mode == .Single ? .Cycle_All : .Single
		set_toast(s.player.loop.mode == .Cycle_All ? "Loop mode: Cycle All Bookmarks" : "Loop mode: Single Section")
		return true
	case 'c':
		loop_clear(&s.player.loop)
		set_toast("Cleared A-B loop")
		return true
	case 'r':
		adjust_rest_interval(-1.0)
		return true
	case 'R':
		adjust_rest_interval(1.0)
		return true
	case 'n':
		step_bookmark(1)
		return true
	case 'p':
		step_bookmark(-1)
		return true
	case 's':
		spd := math.round(s.player.speed * 100.0) / 100.0
		if v := active_video_ptr(); v != nil {
			v.last_speed = spd
			if len(v.bookmarks) > 0 {
				bi := s.player.loop.active_bookmark_idx
				if bi < 0 || bi >= len(v.bookmarks) {
					bi = clamp(s.selected_bm_idx, 0, len(v.bookmarks) - 1)
				}
				v.bookmarks[bi].speed = spd
				save_lib()
				set_toast(fmt.tprintf("Saved speed %.2fx to '%s'", spd, v.bookmarks[bi].label))
			} else {
				save_lib()
				set_toast(fmt.tprintf("Saved speed %.2fx to video", spd))
			}
		} else {
			set_toast("No active video", true)
		}
		return true
	}

	// Pane-specific Vim shortcuts
	switch s.pane {
	case .Library:
		list := filtered_video_indices(context.temp_allocator)
		switch r {
		case 'j':
			if len(list) > 0 {
				s.selected_vid_idx = min(s.selected_vid_idx + 1, len(list) - 1)
			}
			return true
		case 'k':
			if len(list) > 0 {
				s.selected_vid_idx = max(s.selected_vid_idx - 1, 0)
			}
			return true
		case 'g':
			s.selected_vid_idx = 0
			return true
		case 'G':
			if len(list) > 0 {
				s.selected_vid_idx = len(list) - 1
			}
			return true
		case 'd':
			download_selected_video(auto_play = false)
			return true
		case 'f':
			cycle_folder_filter()
			return true
		case 'x':
			if idx := current_selected_video_index(); idx >= 0 && idx < len(s.lib.videos) {
				removed_id := strings.clone(s.lib.videos[idx].id, context.temp_allocator)
				video_destroy(&s.lib.videos[idx])
				ordered_remove(&s.lib.videos, idx)
				if s.playing_vid_id == removed_id {
					player_stop(&s.player)
					delete(s.playing_vid_id)
					s.playing_vid_id = ""
				}
				save_lib()
				set_toast(fmt.tprintf("Removed %s from library", removed_id))
			}
			return true
		}
	case .Player:
		// j/k in Player pane step bookmarks gently or no-op cleanly
		switch r {
		case 'j':
			step_bookmark(1)
			return true
		case 'k':
			step_bookmark(-1)
			return true
		}
	case .Bookmarks:
		bms := active_bookmarks()
		switch r {
		case 'j':
			if len(bms) > 0 {
				s.selected_bm_idx = min(s.selected_bm_idx + 1, len(bms) - 1)
			}
			return true
		case 'k':
			if len(bms) > 0 {
				s.selected_bm_idx = max(s.selected_bm_idx - 1, 0)
			}
			return true
		case 'J':
			move_bookmark(s.selected_bm_idx, 1)
			return true
		case 'K':
			move_bookmark(s.selected_bm_idx, -1)
			return true
		case 'g':
			s.selected_bm_idx = 0
			return true
		case 'G':
			if len(bms) > 0 {
				s.selected_bm_idx = len(bms) - 1
			}
			return true
		case 'e':
			if len(bms) > 0 {
				open_save_bookmark_modal(clamp(s.selected_bm_idx, 0, len(bms) - 1))
			}
			return true
		case 'x':
			if v := active_video_ptr(); v != nil && len(v.bookmarks) > 0 {
				bi := clamp(s.selected_bm_idx, 0, len(v.bookmarks) - 1)
				lbl := strings.clone(v.bookmarks[bi].label, context.temp_allocator)
				bookmark_destroy(&v.bookmarks[bi])
				ordered_remove(&v.bookmarks, bi)
				if s.player.loop.active_bookmark_idx == bi {
					loop_clear(&s.player.loop)
				} else if s.player.loop.active_bookmark_idx > bi {
					s.player.loop.active_bookmark_idx -= 1
				}
				s.selected_bm_idx = clamp(bi, 0, max(0, len(v.bookmarks) - 1))
				save_lib()
				set_toast(fmt.tprintf("Deleted bookmark '%s'", lbl))
			}
			return true
		}
	}
	return false
}

handle_special_key :: proc(a: ^app.App, key: ui.Key, mods: ui.Mods) -> bool {
	if key == .F1 {
		s.modal = s.modal == .Help ? .None : .Help
		return true
	}
	if key == .Escape {
		if s.modal != .None {
			s.modal = .None
			s.want_modal_focus = false
			s.modal_err = ""
			return true
		}
		if s.search_active {
			s.search_active = false
			clear(&s.search_buf)
			ui.focus(0)
			return true
		}
		if s.library_open {
			set_library_open(false)
			return true
		}
		if s.player.loop.phase == .Breathing {
			s.player.loop.enabled = false
			s.player.loop.phase = .Off
			s.player.loop.breath_remaining = 0
			set_toast("Loop stopped")
			return true
		}
		return false
	}

	if s.modal == .Help {
		return false
	}
	if s.modal == .Add_Url {
		if key == .Enter && a.ctx.focus_id == 0 {
			commit_add_url_modal()
			return true
		}
		return false
	}
	if s.modal == .Bookmark_Edit {
		if key == .Enter && a.ctx.focus_id == 0 {
			commit_bookmark_modal()
			return true
		}
		return false
	}
	if s.modal != .None {
		return false
	}

	if s.search_active {
		if key == .Enter && a.ctx.focus_id == 0 {
			s.search_active = false
			ui.focus(0)
			if idx := current_selected_video_index(); idx >= 0 {
				set_active_video(idx, auto_download = true)
			}
			return true
		}
		return false
	}

	ctrl := .Ctrl in mods || .Super in mods
	shift := .Shift in mods

	if key == .Tab {
		cycle_pane(shift ? -1 : 1)
		return true
	}
	if ctrl && key == .K {
		cycle_pane(-1)
		return true
	}

	#partial switch key {
	case .Space:
		if s.player.loop.phase == .Breathing {
			if loop_skip_breath(&s.player.loop) {
				player_set_paused(&s.player, false)
				set_toast("Breath skipped — playing")
			}
		} else if s.player.loaded {
			player_toggle_pause(&s.player)
		} else {
			download_selected_video(auto_play = true)
		}
		return true
	case .Left:
		player_seek_rel(&s.player, shift ? -1.0 : -5.0)
		return true
	case .Right:
		player_seek_rel(&s.player, shift ? 1.0 : 5.0)
		return true
	case .Up:
		if s.pane == .Library {
			list := filtered_video_indices(context.temp_allocator)
			if len(list) > 0 {
				s.selected_vid_idx = max(s.selected_vid_idx - 1, 0)
			}
		} else if s.pane == .Bookmarks {
			if shift {
				move_bookmark(s.selected_bm_idx, -1)
			} else {
				bms := active_bookmarks()
				if len(bms) > 0 {
					s.selected_bm_idx = max(s.selected_bm_idx - 1, 0)
				}
			}
		} else {
			player_seek_rel(&s.player, 30.0)
		}
		return true
	case .Down:
		if s.pane == .Library {
			list := filtered_video_indices(context.temp_allocator)
			if len(list) > 0 {
				s.selected_vid_idx = min(s.selected_vid_idx + 1, len(list) - 1)
			}
		} else if s.pane == .Bookmarks {
			if shift {
				move_bookmark(s.selected_bm_idx, 1)
			} else {
				bms := active_bookmarks()
				if len(bms) > 0 {
					s.selected_bm_idx = min(s.selected_bm_idx + 1, len(bms) - 1)
				}
			}
		} else {
			player_seek_rel(&s.player, -30.0)
		}
		return true
	case .Backspace:
		reset_speed()
		return true
	case .Enter:
		if s.pane == .Library {
			if idx := current_selected_video_index(); idx >= 0 {
				set_active_video(idx, auto_download = true)
				set_library_open(false)
				s.pane = .Player
			}
			return true
		} else if s.pane == .Bookmarks {
			activate_bookmark(s.selected_bm_idx)
			return true
		} else {
			if s.player.loaded {
				player_toggle_pause(&s.player)
			} else {
				download_selected_video(auto_play = true)
			}
			return true
		}
	case .Slash:
		set_library_open(true)
		s.search_active = true
		s.want_modal_focus = true
		return true
	case .A:
		return handle_action_rune(a, 'a')
	case .X:
		return handle_action_rune(a, 'x')
	case .K:
		return handle_action_rune(a, shift ? 'K' : 'k')
	}
	return false
}

// Physical SDL event handler (a.on_event). Consumes keys in normal mode so UI buttons don't double-fire.
handle_sdl_event :: proc(a: ^app.App, e: ^sdl.Event) -> bool {
	if e.type == .TEXT_INPUT {
		if s.modal == .None && !s.search_active {
			return true
		}
		if s.modal == .Help {
			return true
		}
		return false
	}
	if e.type != .KEY_DOWN {
		return false
	}

	mods: ui.Mods
	m := e.key.mod
	if .LSHIFT in m || .RSHIFT in m do mods += {.Shift}
	if .LCTRL in m || .RCTRL in m do mods += {.Ctrl}
	if .LALT in m || .RALT in m do mods += {.Alt}
	if .LGUI in m || .RGUI in m do mods += {.Super}

	kc := e.key.key
	switch kc {
	case sdl.K_F1:
		return handle_special_key(a, .F1, mods)
	case sdl.K_ESCAPE:
		return handle_special_key(a, .Escape, mods)
	case sdl.K_RETURN, sdl.K_KP_ENTER:
		if s.modal == .None && !s.search_active {
			return handle_special_key(a, .Enter, mods)
		}
		if (s.modal == .Add_Url || s.modal == .Bookmark_Edit) && a.ctx.focus_id == 0 {
			return handle_special_key(a, .Enter, mods)
		}
		return false
	case sdl.K_TAB:
		if s.modal == .None {
			return handle_special_key(a, .Tab, mods)
		}
		return false
	}

	if s.modal != .None && s.modal != .Help {
		return false
	}
	if s.search_active {
		return false
	}

	// Ctrl+b toggle drawer; Ctrl+h / Ctrl+l pane cycle
	if .Ctrl in mods {
		if kc == sdl.K_B {
			set_library_open(!s.library_open)
			return true
		}
		if kc == sdl.K_H {
			cycle_pane(-1)
			return true
		}
		if kc == sdl.K_L {
			cycle_pane(1)
			return true
		}
	}

	switch kc {
	case sdl.K_SPACE:
		return handle_special_key(a, .Space, mods)
	case sdl.K_LEFT:
		return handle_special_key(a, .Left, mods)
	case sdl.K_RIGHT:
		return handle_special_key(a, .Right, mods)
	case sdl.K_UP:
		return handle_special_key(a, .Up, mods)
	case sdl.K_DOWN:
		return handle_special_key(a, .Down, mods)
	case sdl.K_BACKSPACE:
		return handle_special_key(a, .Backspace, mods)
	}

	// Map printable SDL keycodes (with Shift awareness for ? { } L G R)
	shift := .Shift in mods
	r: rune = 0
	switch kc {
	case sdl.K_SLASH:
		r = shift ? '?' : '/'
	case sdl.K_LEFTBRACKET:
		r = shift ? '{' : '['
	case sdl.K_RIGHTBRACKET:
		r = shift ? '}' : ']'
	case sdl.K_MINUS, sdl.K_KP_MINUS:
		r = shift ? '_' : '-'
	case sdl.K_EQUALS, sdl.K_KP_PLUS:
		r = shift ? '+' : '='
	case sdl.K_UNDERSCORE:
		r = '_'
	case sdl.K_PLUS:
		r = '+'
	case sdl.K_COMMA:
		r = ','
	case sdl.K_PERIOD:
		r = '.'
	case sdl.K_0:
		r = '0'
	case sdl.K_1:
		r = '1'
	case sdl.K_2:
		r = '2'
	case sdl.K_3:
		r = '3'
	case sdl.K_9:
		r = '9'
	case sdl.K_A:
		r = shift ? 'A' : 'a'
	case sdl.K_B:
		r = shift ? 'B' : 'b'
	case sdl.K_C:
		r = shift ? 'C' : 'c'
	case sdl.K_D:
		r = shift ? 'D' : 'd'
	case sdl.K_E:
		r = shift ? 'E' : 'e'
	case sdl.K_F:
		r = shift ? 'F' : 'f'
	case sdl.K_G:
		r = shift ? 'G' : 'g'
	case sdl.K_H:
		r = shift ? 'H' : 'h'
	case sdl.K_I:
		r = shift ? 'I' : 'i'
	case sdl.K_J:
		r = shift ? 'J' : 'j'
	case sdl.K_K:
		r = shift ? 'K' : 'k'
	case sdl.K_L:
		r = shift ? 'L' : 'l'
	case sdl.K_M:
		r = shift ? 'M' : 'm'
	case sdl.K_N:
		r = shift ? 'N' : 'n'
	case sdl.K_O:
		r = shift ? 'O' : 'o'
	case sdl.K_P:
		r = shift ? 'P' : 'p'
	case sdl.K_Q:
		r = shift ? 'Q' : 'q'
	case sdl.K_R:
		r = shift ? 'R' : 'r'
	case sdl.K_S:
		r = shift ? 'S' : 's'
	case sdl.K_T:
		r = shift ? 'T' : 't'
	case sdl.K_X:
		r = shift ? 'X' : 'x'
	}
	if r != 0 {
		return handle_action_rune(a, r)
	}
	return false
}

// Synthetic key/text handler for vui-ctl / vui-test automation.
process_synthetic_frame_keys :: proc(a: ^app.App) {
	in_ := &a.input
	for k in ui.Key {
		if k in in_.keys_pressed {
			_ = handle_special_key(a, k, in_.mods)
		}
	}
	if (s.modal == .None && !s.search_active) || s.modal == .Help {
		if in_.text != "" {
			for r in in_.text {
				_ = handle_action_rune(a, r)
			}
		}
	}
}
