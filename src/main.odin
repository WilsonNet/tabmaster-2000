package tabmaster

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"
import "core:time"
import sdl "vendor:sdl3"
import ui "vinland:vui"
import "vinland:vui/app"
import "vinland:vui/fonts"
import "vinland:vui/icons"

LOGO_PNG :: #load("../assets/logo.png")
APP_VERSION :: #config(APP_VERSION, "dev")

print_usage :: proc() {
	fmt.println("Usage: tabmaster-2000 [options]")
	fmt.println("  --config-dir <dir>  Override $XDG_CONFIG_HOME/tabmaster-2000")
	fmt.println("  --cache-dir <dir>   Override $XDG_CACHE_HOME/tabmaster-2000")
	fmt.println("  --data <dir>        Override both config and cache directories")
	fmt.println("  --seed <dir>        Seed library.json and videos/ if target is empty")
	fmt.println("  -V, --version       Print version and exit")
	fmt.println("  -h, --help          Show this help and exit")
}

parse_cli_arg :: proc(flag: string, def := "") -> string {
	args := os.args
	eq_prefix := strings.concatenate({flag, "="}, context.temp_allocator)
	for i := 1; i < len(args); i += 1 {
		if args[i] == flag && i + 1 < len(args) {
			return strings.clone(args[i + 1])
		}
		if strings.has_prefix(args[i], eq_prefix) {
			return strings.clone(args[i][len(eq_prefix):])
		}
	}
	return strings.clone(def)
}

seed_dirs :: proc(config_dir, cache_dir, seed_dir: string) {
	if seed_dir == "" {
		return
	}
	abs_seed := seed_dir
	if !filepath.is_abs(seed_dir) {
		if cwd, cerr := os.get_working_directory(context.temp_allocator); cerr == nil {
			abs_seed, _ = filepath.join({cwd, seed_dir}, context.temp_allocator)
		}
	}
	_ = os.make_directory_all(config_dir)
	_ = os.make_directory_all(cache_dir)
	dst_lib, _ := filepath.join({config_dir, "library.json"}, context.temp_allocator)
	src_lib, _ := filepath.join({abs_seed, "library.json"}, context.temp_allocator)
	if !os.exists(dst_lib) && os.exists(src_lib) {
		if bytes, err := os.read_entire_file(src_lib, context.temp_allocator); err == nil {
			_ = os.write_entire_file(dst_lib, bytes)
		}
	}
	dst_vids, _ := filepath.join({cache_dir, "videos"}, context.temp_allocator)
	src_vids, _ := filepath.join({abs_seed, "videos"}, context.temp_allocator)
	if !os.exists(dst_vids) && os.exists(src_vids) {
		_ = os.symlink(src_vids, dst_vids)
	}
}

main :: proc() {
	for arg in os.args[1:] {
		if arg == "--version" || arg == "-V" {
			fmt.printfln("tabmaster-2000 %s", APP_VERSION)
			return
		}
		if arg == "--help" || arg == "-h" {
			print_usage()
			return
		}
	}

	data_override := parse_cli_arg("--data", "")
	defer delete(data_override)
	cfg_arg := parse_cli_arg("--config-dir", "")
	cache_arg := parse_cli_arg("--cache-dir", "")

	if cfg_arg != "" {
		s.config_dir = cfg_arg
	} else if data_override != "" {
		s.config_dir = strings.clone(data_override)
	} else {
		s.config_dir = default_config_dir()
	}

	if cache_arg != "" {
		s.cache_dir = cache_arg
	} else if data_override != "" {
		s.cache_dir = strings.clone(data_override)
	} else {
		s.cache_dir = default_cache_dir()
	}

	seed_dir := parse_cli_arg("--seed", "")
	seed_dirs(s.config_dir, s.cache_dir, seed_dir)
	delete(seed_dir)
	s.lib_path, _ = filepath.join({s.config_dir, "library.json"}, context.allocator)

	app.run({
		config = {
			title        = "TabMaster 2000",
			size         = {540, 900},
			min_size     = {400, 560},
			control_port = 7425,
			app_id       = "tabmaster-2000",
			icon_png     = LOGO_PNG,
		},
		setup = proc(a: ^app.App) {
			fonts.register(a.ctx)
			s.ic = icons.register(a.ctx)
			s.logo_icon = register_logo_icon(a.ctx)
			setup_theme(a.ctx)
			app.keep(&s)
			a.on_event = handle_sdl_event
			a.on_command = handle_control_command
		},
		init = proc(a: ^app.App) {
			loaded_lib, ok := library_load(s.lib_path)
			if ok {
				s.lib = loaded_lib
			} else {
				s.lib = library_default()
			}
			s.modal = .None
			s.yt.wake_event = a.user_event
			_ = player_init(&s.player, a)
			s.player.loop.rest_interval_sec = clamp(s.lib.default_loop_interval_sec, 0.0, 30.0)
			s.last_tick_ns = sdl.GetTicksNS()

			// Auto-select first video and start directly on video + bookmarks (open drawer only when empty)
			s.bookmarks_open = true
			if len(s.lib.videos) > 0 {
				s.library_open = false
				s.pane = .Bookmarks
				set_active_video(0, auto_download = false)
			} else {
				s.library_open = true
				s.pane = .Library
			}
		},
		frame = proc(a: ^app.App) {
			now_ns := sdl.GetTicksNS()
			dt := s.last_tick_ns > 0 ? f64(now_ns - s.last_tick_ns) / 1e9 : 0.016
			dt = clamp(dt, 0.0, 0.25)
			s.last_tick_ns = now_ns
			s.now_sec = f64(now_ns - a.start_tick) / 1e9

			process_yt_results()
			process_synthetic_frame_keys(a)

			// Prevent focused vui buttons from stealing Space/Enter in normal mode
			if s.modal == .None && !s.search_active && a.ctx.focus_id != 0 {
				ui.focus(0)
			}

			bms := active_bookmarks()
			wrapped := player_update(&s.player, a, dt, bms, s.lib.default_loop_interval_sec)
			if wrapped {
				if s.player.loop.phase == .Breathing {
					set_toast(fmt.tprintf("Rep #%d done — breathe %.0fs", s.player.loop.rep_count + 1, s.player.loop.rest_interval_sec))
				}
			}

			if !s.player.paused || s.player.loop.phase == .Breathing || yt_is_busy(&s.yt) {
				a.dirty_frames = max(a.dirty_frames, 2)
			}

			build_ui(a)
		},
		shutdown = proc(a: ^app.App) {
			save_lib()
			player_shutdown(&s.player, a)
			library_destroy(&s.lib)
			delete(s.config_dir)
			delete(s.cache_dir)
			delete(s.lib_path)
			delete(s.playing_vid_id)
			delete(s.folder_filter)
			delete(s.toast_msg)
			delete(s.search_buf)
			delete(s.url_buf)
			delete(s.folder_buf)
			delete(s.bm_label_buf)
			delete(s.bm_speed_buf)
			delete(s.bm_interval_buf)
		},
	})
}

handle_control_command :: proc(a: ^app.App, cmd: string, args: map[string]string) -> string {
	_ = a
	switch cmd {
	case "state":
		dl_st, _, dl_pct, _ := yt_snapshot(&s.yt, context.temp_allocator)
		v := active_video_ptr()
		bm_count := v != nil ? len(v.bookmarks) : 0
		vid_id := v != nil ? v.id : ""
		sb := strings.builder_make(context.temp_allocator)
		strings.write_string(&sb, "{")
		fmt.sbprintf(&sb, `"pane":"%s",`, pane_label(s.pane))
		fmt.sbprintf(&sb, `"library_open":%s,`, s.library_open ? "true" : "false")
		fmt.sbprintf(&sb, `"bookmarks_open":%s,`, s.bookmarks_open ? "true" : "false")
		fmt.sbprintf(&sb, `"modal":"%v",`, s.modal)
		fmt.sbprintf(&sb, `"video_count":%d,`, len(s.lib.videos))
		fmt.sbprintf(&sb, `"active_video":`)
		ui.json_str(&sb, vid_id)
		fmt.sbprintf(&sb, `,"bookmark_count":%d,`, bm_count)
		fmt.sbprintf(&sb, `"pos_sec":%.3f,`, s.player.pos_sec)
		fmt.sbprintf(&sb, `"duration_sec":%.3f,`, s.player.duration_sec)
		fmt.sbprintf(&sb, `"speed":%.2f,`, s.player.speed)
		fmt.sbprintf(&sb, `"paused":%s,`, s.player.paused ? "true" : "false")
		fmt.sbprintf(&sb, `"has_video_frame":%s,`, s.player.has_video_frame ? "true" : "false")
		fmt.sbprintf(&sb, `"loop_enabled":%s,`, s.player.loop.enabled ? "true" : "false")
		fmt.sbprintf(&sb, `"loop_mode":"%v",`, s.player.loop.mode)
		fmt.sbprintf(&sb, `"loop_phase":"%v",`, s.player.loop.phase)
		fmt.sbprintf(&sb, `"rest_interval_sec":%.1f,`, s.player.loop.rest_interval_sec)
		fmt.sbprintf(&sb, `"breath_remaining":%.2f,`, s.player.loop.breath_remaining)
		fmt.sbprintf(&sb, `"download_status":"%v",`, dl_st)
		fmt.sbprintf(&sb, `"download_pct":%.1f`, dl_pct)
		strings.write_string(&sb, "}")
		return strings.clone(strings.to_string(sb), context.temp_allocator)

	case "set-pos":
		sec_str := args["sec"]
		if v, ok := strconv.parse_f64(sec_str); ok {
			player_seek_abs(&s.player, v)
			return `{"ok":true}`
		}
		return `{"ok":false,"error":"invalid sec"}`

	case "download":
		download_selected_video(auto_play = true)
		return `{"ok":true}`

	case "trigger-breath":
		// Deterministic test helper: ensure valid loop and jump into Breathing phase
		if !loop_is_valid_range(s.player.loop) {
			s.player.loop.has_a = true
			s.player.loop.has_b = true
			s.player.loop.a_sec = 0.0
			s.player.loop.b_sec = 2.0
			s.player.loop.enabled = true
			s.player.loop.phase = .Playing_Range
		}
		s.player.paused = false
		s.player.pos_sec = s.player.loop.b_sec + 0.1
		act := loop_tick(&s.player.loop, s.player.pos_sec, false, 0.016, active_bookmarks(), s.lib.default_loop_interval_sec)
		player_apply_loop_actions(&s.player, act)
		return `{"ok":true}`
	}
	return ""
}
