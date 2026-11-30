package tabmaster

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strings"
import "core:sync"
import "core:time"
import ui "vinland:vui"
import "vinland:vui/app"
import "vinland:vui/icons"

Pane :: enum {
	Library,
	Player,
	Bookmarks,
}

Modal :: enum {
	None,
	Help,
	Add_Url,
	Bookmark_Edit,
}

App_State :: struct {
	config_dir:       string,
	cache_dir:        string,
	lib_path:         string,
	lib:              Library,
	player:           Player,
	yt:               Yt_Worker,
	ic:               icons.Icons,
	logo_icon:        ui.Icon,

	pane:             Pane,
	library_open:     bool,
	bookmarks_open:   bool,
	modal:            Modal,
	want_modal_focus: bool,

	// Library browser state
	selected_vid_idx: int,    // index in filtered list
	playing_vid_id:   string, // id of video currently loaded/selected in stage
	folder_filter:    string, // "" = All
	search_buf:       [dynamic]u8,
	search_active:    bool,

	// Bookmarks inspector state
	selected_bm_idx:  int,

	// Add URL modal inputs
	url_buf:          [dynamic]u8,
	folder_buf:       [dynamic]u8,
	modal_err:        string,

	// Bookmark edit/save modal inputs
	bm_label_buf:     [dynamic]u8,
	bm_speed_buf:     [dynamic]u8,
	bm_interval_buf:  [dynamic]u8,
	bm_editing_idx:   int, // -1 = creating new, >= 0 = editing existing
	bm_pending_a:     f64,
	bm_pending_b:     f64,

	// Toast feedback
	toast_msg:        string,
	toast_is_err:     bool,
	toast_until_sec:  f64,
	now_sec:          f64,
	last_tick_ns:     u64,

	// Test/synthetic override
	synthetic_pos:    bool,
}

s: App_State

setup_theme :: proc(ctx: ^ui.Context) {
	t := &ctx.theme
	// Dimly Lit Practice Studio Console palette
	shell      := ui.rgb(0x0E0F12)
	canvas     := ui.rgb(0x131519)
	surface    := ui.rgb(0x1A1D23)
	surface_hi := ui.rgb(0x242830)
	stage      := ui.rgb(0x08090B)
	border     := ui.rgb(0x2A2E37)
	ink        := ui.rgb(0xF2EFE9)
	ink_muted  := ui.rgb(0x9A9892)
	ink_dim    := ui.rgb(0x88857E)
	accent     := ui.rgb(0xE59A38)
	accent_hi  := ui.rgb(0xF2AE52)
	accent_soft := ui.rgb(0x2D2315)
	ok_col     := ui.rgb(0x42B87A)
	warn_col   := ui.rgb(0xE59A38)
	breath_col := ui.rgb(0xD96B43)

	ui.theme_set_color(t, "shell", shell, shell)
	ui.theme_set_color(t, "canvas", canvas, canvas)
	ui.theme_set_color(t, "surface", surface, surface)
	ui.theme_set_color(t, "surface-hi", surface_hi, surface_hi)
	ui.theme_set_color(t, "stage", stage, stage)
	ui.theme_set_color(t, "border", border, border)
	ui.theme_set_color(t, "ink", ink, ink)
	ui.theme_set_color(t, "ink-muted", ink_muted, ink_muted)
	ui.theme_set_color(t, "ink-dim", ink_dim, ink_dim)
	ui.theme_set_color(t, "accent", accent, accent)
	ui.theme_set_color(t, "accent-hi", accent_hi, accent_hi)
	ui.theme_set_color(t, "accent-soft", accent_soft, accent_soft)
	ui.theme_set_color(t, "ok", ok_col, ok_col)
	ui.theme_set_color(t, "warn", warn_col, warn_col)
	ui.theme_set_color(t, "breath", breath_col, breath_col)
	ui.theme_changed()
	ui.set_dark(true)
}

register_logo_icon :: proc(ctx: ^ui.Context) -> ui.Icon {
	paths := [?]ui.Icon_Path{
		{
			d        = "M12 2 C16.2 2 19.5 4.5 19.5 8.5 C19.5 13.8 15.2 19.5 12 22 C8.8 19.5 4.5 13.8 4.5 8.5 C4.5 4.5 7.8 2 12 2 Z M9.8 7.4 L15.4 10.7 L9.8 14.0 Z M9.4 15.6 H14.6 V16.9 H9.4 Z",
			even_odd = true,
		},
		{
			d        = "M2.0 4.5 H4.0 V6.0 H3.4 V17.0 H4.0 V18.5 H2.0 Z M22.0 4.5 H20.0 V6.0 H20.6 V17.0 H20.0 V18.5 H22.0 Z",
			even_odd = true,
		},
	}
	return ui.icon_register(ctx, "tabmaster-logo", {24, 24}, paths[:])
}

set_toast :: proc(msg: string, is_err := false, duration_sec: f64 = 3.2) {
	delete(s.toast_msg)
	s.toast_msg = strings.clone(msg)
	s.toast_is_err = is_err
	s.toast_until_sec = s.now_sec + duration_sec
}

save_lib :: proc() {
	if s.lib_path != "" {
		_ = library_save(s.lib_path, &s.lib)
	}
}

filtered_video_indices :: proc(allocator := context.temp_allocator) -> []int {
	out := make([dynamic]int, allocator)
	q := strings.trim_space(strings.to_lower(string(s.search_buf[:]), context.temp_allocator))
	for v, i in s.lib.videos {
		if s.folder_filter != "" && v.folder != s.folder_filter {
			continue
		}
		if q != "" {
			tl := strings.to_lower(v.title, context.temp_allocator)
			cl := strings.to_lower(v.channel, context.temp_allocator)
			fl := strings.to_lower(v.folder, context.temp_allocator)
			if !strings.contains(tl, q) && !strings.contains(cl, q) && !strings.contains(fl, q) {
				continue
			}
		}
		append(&out, i)
	}
	return out[:]
}

current_selected_video_index :: proc() -> int {
	list := filtered_video_indices(context.temp_allocator)
	if len(list) == 0 {
		return -1
	}
	idx := clamp(s.selected_vid_idx, 0, len(list) - 1)
	s.selected_vid_idx = idx
	return list[idx]
}

active_video_index :: proc() -> int {
	if s.playing_vid_id != "" {
		if idx := library_find_video_idx(&s.lib, s.playing_vid_id); idx >= 0 {
			return idx
		}
	}
	return current_selected_video_index()
}

active_video_ptr :: proc() -> ^Video_Item {
	idx := active_video_index()
	if idx < 0 || idx >= len(s.lib.videos) {
		return nil
	}
	return &s.lib.videos[idx]
}

active_bookmarks :: proc() -> []Bookmark {
	v := active_video_ptr()
	if v == nil {
		return nil
	}
	return v.bookmarks[:]
}

set_active_video :: proc(idx: int, auto_download := false) {
	if idx < 0 || idx >= len(s.lib.videos) {
		return
	}
	v := &s.lib.videos[idx]
	delete(s.playing_vid_id)
	s.playing_vid_id = strings.clone(v.id)
	s.selected_bm_idx = 0
	loop_clear(&s.player.loop)
	s.player.loop.rest_interval_sec = clamp(s.lib.default_loop_interval_sec, 0.0, 30.0)

	fpath, exists := video_file_path(s.cache_dir, v^, context.temp_allocator)
	if exists {
		spd := v.last_speed >= 0.25 && v.last_speed <= 2.0 ? v.last_speed : 1.0
		player_load_file(&s.player, fpath, v.last_pos_sec, spd)
		set_toast(fmt.tprintf("Loaded %s", v.title))
	} else {
		player_stop(&s.player)
		if auto_download {
			if yt_start_download(&s.yt, v^, s.cache_dir, auto_play = true) {
				set_toast(fmt.tprintf("Downloading %s via yt-dlp...", v.id))
			} else {
				set_toast("Download already in progress", true)
			}
		} else {
			set_toast("Not downloaded yet — press [Enter] or [d] to fetch via yt-dlp")
		}
	}
}

download_selected_video :: proc(auto_play := true) {
	idx := current_selected_video_index()
	if idx < 0 {
		idx = active_video_index()
	}
	if idx < 0 {
		set_toast("No video selected", true)
		return
	}
	v := &s.lib.videos[idx]
	delete(s.playing_vid_id)
	s.playing_vid_id = strings.clone(v.id)
	fpath, exists := video_file_path(s.cache_dir, v^, context.temp_allocator)
	if exists {
		spd := v.last_speed >= 0.25 && v.last_speed <= 2.0 ? v.last_speed : 1.0
		player_load_file(&s.player, fpath, v.last_pos_sec, spd)
		set_toast(fmt.tprintf("Playing local file %s", v.id))
		return
	}
	if yt_start_download(&s.yt, v^, s.cache_dir, auto_play = auto_play) {
		set_toast(fmt.tprintf("Downloading %s via yt-dlp...", v.id))
	} else {
		set_toast("A yt-dlp job is already running", true)
	}
}

process_yt_results :: proc() {
	sync.mutex_lock(&s.yt.mutex)
	kind := s.yt.pending_kind
	if kind == .None {
		sync.mutex_unlock(&s.yt.mutex)
		return
	}
	s.yt.pending_kind = .None
	res_id := strings.clone(s.yt.res_id, context.temp_allocator)
	res_url := strings.clone(s.yt.res_url, context.temp_allocator)
	res_folder := strings.clone(s.yt.res_folder, context.temp_allocator)
	res_title := strings.clone(s.yt.res_title, context.temp_allocator)
	res_channel := strings.clone(s.yt.res_channel, context.temp_allocator)
	res_duration := s.yt.res_duration
	res_file := strings.clone(s.yt.res_file, context.temp_allocator)
	res_error := strings.clone(s.yt.res_error, context.temp_allocator)
	res_auto_play := s.yt.res_auto_play
	sync.mutex_unlock(&s.yt.mutex)

	switch kind {
	case .None:
	case .Meta_Added:
		if existing := library_find_video_idx(&s.lib, res_id); existing >= 0 {
			v := &s.lib.videos[existing]
			delete(v.title)
			delete(v.channel)
			v.title = strings.clone(res_title)
			v.channel = strings.clone(res_channel)
			if res_duration > 0 {
				v.duration_sec = res_duration
			}
			set_toast(fmt.tprintf("Updated metadata: %s", v.title))
		} else {
			item := Video_Item{
				id           = strings.clone(res_id),
				url          = strings.clone(res_url),
				title        = strings.clone(res_title),
				channel      = strings.clone(res_channel),
				duration_sec = res_duration,
				folder       = strings.clone(res_folder),
				last_speed   = 1.0,
			}
			append(&s.lib.videos, item)
			delete(s.playing_vid_id)
			s.playing_vid_id = strings.clone(item.id)
			// Point selected_vid_idx to new video in filtered list
			s.folder_filter = ""
			clear(&s.search_buf)
			s.selected_vid_idx = len(s.lib.videos) - 1
			set_toast(fmt.tprintf("Added: %s", item.title))
		}
		save_lib()
	case .Download_Finished:
		set_toast(fmt.tprintf("Downloaded %s", res_id))
		if res_auto_play {
			if idx := library_find_video_idx(&s.lib, res_id); idx >= 0 {
				v := &s.lib.videos[idx]
				delete(s.playing_vid_id)
				s.playing_vid_id = strings.clone(v.id)
				spd := v.last_speed >= 0.25 && v.last_speed <= 2.0 ? v.last_speed : 1.0
				player_load_file(&s.player, res_file, v.last_pos_sec, spd)
			}
		}
	case .Failed:
		set_toast(res_error != "" ? res_error : "yt-dlp failed", true, 5.0)
	}
}

set_text_buf :: proc(buf: ^[dynamic]u8, text: string) {
	clear(buf)
	append(buf, ..transmute([]u8)text)
}

set_library_open :: proc(open: bool) {
	s.library_open = open
	if open {
		s.pane = .Library
	} else {
		s.search_active = false
		if s.pane == .Library {
			s.pane = s.bookmarks_open ? .Bookmarks : .Player
		}
	}
}

set_bookmarks_open :: proc(open: bool) {
	s.bookmarks_open = open
	if !open && s.pane == .Bookmarks {
		s.pane = .Player
	}
}
