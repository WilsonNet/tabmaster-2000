package tabmaster

import "base:runtime"
import "core:c"
import "core:fmt"
import "core:math"
import "core:mem"
import "core:os"
import "core:strings"
import "core:sync"
import gl "vendor:OpenGL"
import sdl "vendor:sdl3"
import ui "vinland:vui"
import "vinland:vui/app"
import vsg "vinland:vui/sdlgpu"

VIDEO_W :: 960
VIDEO_H :: 540
VIDEO_STRIDE :: VIDEO_W * 4

Loop_Mode :: enum {
	Single,
	Cycle_All,
}

Loop_Phase :: enum {
	Off,
	Playing_Range,
	Breathing,
}

Loop_State :: struct {
	enabled:             bool,
	mode:                Loop_Mode,
	phase:               Loop_Phase,
	has_a:               bool,
	has_b:               bool,
	a_sec:               f64,
	b_sec:               f64,
	rest_interval_sec:   f64,
	breath_remaining:    f64,
	rep_count:           int,
	active_bookmark_idx: int,
	wrap_cooldown:       f64,
}

Loop_Tick_Actions :: struct {
	should_seek:      bool,
	seek_sec:         f64,
	should_pause:     bool,
	should_unpause:   bool,
	should_set_speed: bool,
	target_speed:     f64,
	loop_wrapped:     bool,
}

loop_default :: proc() -> Loop_State {
	return Loop_State{
		mode = .Single,
		phase = .Off,
		rest_interval_sec = 5.0,
		active_bookmark_idx = -1,
	}
}

loop_is_valid_range :: proc(ls: Loop_State) -> bool {
	return ls.has_a && ls.has_b && ls.b_sec > ls.a_sec + 0.1
}

loop_set_a :: proc(ls: ^Loop_State, sec: f64) {
	ls.has_a = true
	ls.a_sec = max(0.0, sec)
	if ls.has_b && ls.b_sec <= ls.a_sec + 0.1 {
		ls.has_b = false
		ls.enabled = false
		ls.phase = .Off
	}
	ls.active_bookmark_idx = -1
}

loop_set_b :: proc(ls: ^Loop_State, sec: f64) {
	s := max(0.0, sec)
	if !ls.has_a {
		ls.has_a = true
		ls.a_sec = max(0.0, s - 8.0)
	}
	if s <= ls.a_sec + 0.1 {
		s = ls.a_sec + 1.0
	}
	ls.has_b = true
	ls.b_sec = s
	ls.enabled = true
	ls.phase = .Playing_Range
	ls.breath_remaining = 0
	ls.active_bookmark_idx = -1
}

loop_clear :: proc(ls: ^Loop_State) {
	ls.enabled = false
	ls.has_a = false
	ls.has_b = false
	ls.a_sec = 0
	ls.b_sec = 0
	ls.phase = .Off
	ls.breath_remaining = 0
	ls.active_bookmark_idx = -1
}

loop_toggle :: proc(ls: ^Loop_State) -> (ok: bool) {
	if !loop_is_valid_range(ls^) {
		ls.enabled = false
		ls.phase = .Off
		return false
	}
	ls.enabled = !ls.enabled
	if ls.enabled {
		ls.phase = .Playing_Range
		ls.breath_remaining = 0
	} else {
		ls.phase = .Off
		ls.breath_remaining = 0
	}
	return true
}

loop_arm_bookmark :: proc(ls: ^Loop_State, idx: int, bm: Bookmark, default_interval: f64) -> (act: Loop_Tick_Actions) {
	ls.has_a = true
	ls.has_b = true
	ls.a_sec = max(0.0, bm.start_sec)
	ls.b_sec = max(ls.a_sec + 0.2, bm.end_sec)
	ls.active_bookmark_idx = idx
	if bm.interval_sec >= 0 {
		ls.rest_interval_sec = clamp(bm.interval_sec, 0.0, 30.0)
	} else {
		ls.rest_interval_sec = clamp(default_interval, 0.0, 30.0)
	}
	ls.enabled = true
	ls.phase = .Playing_Range
	ls.breath_remaining = 0
	ls.wrap_cooldown = 0.45
	act.should_seek = true
	act.seek_sec = ls.a_sec
	act.should_unpause = true
	if bm.speed >= 0.25 && bm.speed <= 2.0 {
		act.should_set_speed = true
		act.target_speed = bm.speed
	}
	return act
}

loop_skip_breath :: proc(ls: ^Loop_State) -> (should_unpause: bool) {
	if ls.phase != .Breathing {
		return false
	}
	ls.breath_remaining = 0
	ls.rep_count += 1
	ls.phase = .Playing_Range
	ls.wrap_cooldown = 0.45
	return true
}

// Pure state-machine step for A-B / bookmark looping and breath intervals.
loop_tick :: proc(
	ls: ^Loop_State,
	pos_sec: f64,
	paused: bool,
	dt: f64,
	bookmarks: []Bookmark,
	default_interval: f64,
) -> (act: Loop_Tick_Actions) {
	if !ls.enabled {
		if ls.phase != .Off {
			ls.phase = .Off
			ls.breath_remaining = 0
		}
		ls.wrap_cooldown = 0
		return act
	}

	if ls.wrap_cooldown > 0 {
		if pos_sec < ls.b_sec - 0.1 {
			ls.wrap_cooldown = 0
		} else {
			ls.wrap_cooldown = max(0.0, ls.wrap_cooldown - max(0.0, dt))
		}
	}

	if ls.phase == .Breathing {
		ls.breath_remaining -= max(0.0, dt)
		if ls.breath_remaining <= 0 {
			ls.breath_remaining = 0
			ls.rep_count += 1
			ls.phase = .Playing_Range
			ls.wrap_cooldown = 0.45
			act.should_unpause = true
		}
		return act
	}

	if !loop_is_valid_range(ls^) {
		ls.enabled = false
		ls.phase = .Off
		return act
	}

	ls.phase = .Playing_Range

	if !paused && ls.wrap_cooldown <= 0 && pos_sec >= ls.b_sec {
		act.loop_wrapped = true
		next_a := ls.a_sec
		next_b := ls.b_sec
		next_speed: f64 = 0
		next_interval := ls.rest_interval_sec

		if ls.mode == .Cycle_All && len(bookmarks) > 0 {
			next_idx := 0
			if ls.active_bookmark_idx >= 0 {
				next_idx = (ls.active_bookmark_idx + 1) % len(bookmarks)
			}
			ls.active_bookmark_idx = next_idx
			bm := bookmarks[next_idx]
			next_a = max(0.0, bm.start_sec)
			next_b = max(next_a + 0.2, bm.end_sec)
			ls.a_sec = next_a
			ls.b_sec = next_b
			if bm.speed >= 0.25 && bm.speed <= 2.0 {
				next_speed = bm.speed
			}
			if bm.interval_sec >= 0 {
				next_interval = clamp(bm.interval_sec, 0.0, 30.0)
				ls.rest_interval_sec = next_interval
			} else {
				next_interval = ls.rest_interval_sec
			}
		}
		_ = default_interval

		act.should_seek = true
		act.seek_sec = next_a
		if next_speed > 0 {
			act.should_set_speed = true
			act.target_speed = next_speed
		}

		if next_interval > 0.05 {
			act.should_pause = true
			ls.phase = .Breathing
			ls.breath_remaining = next_interval
		} else {
			ls.rep_count += 1
			ls.phase = .Playing_Range
			ls.wrap_cooldown = 0.45
		}
	}
	return act
}

Player :: struct {
	mpv:             Mpv_Handle,
	rctx:            Mpv_Render_Context,
	frame_buf:       []u8,
	frame_dirty:     bool, // atomic flag written from mpv render thread
	video_img:       ui.Image_Id,
	gpu_tex:         ^sdl.GPUTexture,
	gpu_xfer:        ^sdl.GPUTransferBuffer,
	gl_tex:          u32,
	has_video_frame: bool,
	loaded:          bool,
	loaded_path:     string,
	pos_sec:         f64,
	duration_sec:    f64,
	paused:          bool,
	speed:           f64,
	volume:          f64,
	muted:           bool,
	eof:             bool,
	wake_app:        ^app.App,
	loop:            Loop_State,
	init_ok:         bool,
}

@(private)
mpv_update_cb :: proc "c" (cb_ctx: rawptr) {
	context = runtime.default_context()
	p := cast(^Player)cb_ctx
	if p == nil {
		return
	}
	sync.atomic_store(&p.frame_dirty, true)
	if p.wake_app != nil && p.wake_app.user_event != 0 {
		ev: sdl.Event
		ev.type = cast(sdl.EventType)p.wake_app.user_event
		_ = sdl.PushEvent(&ev)
	}
}

player_init :: proc(p: ^Player, a: ^app.App) -> bool {
	p.wake_app = a
	p.speed = 1.0
	p.volume = 100.0
	p.paused = true
	p.loop = loop_default()

	// Ensure C locale numeric formatting before mpv_create
	_ = setlocale(LC_NUMERIC, "C")

	p.mpv = mpv_create()
	if p.mpv == nil {
		fmt.eprintln("tabmaster: mpv_create failed")
		return false
	}

	_ = mpv_set_option_string(p.mpv, "vo", "libmpv")
	_ = mpv_set_option_string(p.mpv, "hwdec", "no")
	_ = mpv_set_option_string(p.mpv, "keep-open", "yes")
	_ = mpv_set_option_string(p.mpv, "osd-level", "0")
	_ = mpv_set_option_string(p.mpv, "ytdl", "no")
	_ = mpv_set_option_string(p.mpv, "audio-pitch-correction", "yes")
	_ = mpv_set_option_string(p.mpv, "hr-seek", "yes")
	if os.get_env("VUI_HIDDEN", context.temp_allocator) != "" || os.get_env("TABMASTER_NO_AUDIO", context.temp_allocator) != "" {
		_ = mpv_set_option_string(p.mpv, "ao", "null")
		_ = mpv_set_option_string(p.mpv, "mute", "yes")
	}

	if rc := mpv_initialize(p.mpv); rc < 0 {
		fmt.eprintfln("tabmaster: mpv_initialize failed: %s", mpv_error_string(rc))
		mpv_terminate_destroy(p.mpv)
		p.mpv = nil
		return false
	}

	_ = mpv_observe_property(p.mpv, 1, "time-pos", .DOUBLE)
	_ = mpv_observe_property(p.mpv, 2, "duration", .DOUBLE)
	_ = mpv_observe_property(p.mpv, 3, "pause", .FLAG)
	_ = mpv_observe_property(p.mpv, 4, "speed", .DOUBLE)
	_ = mpv_observe_property(p.mpv, 5, "volume", .DOUBLE)
	_ = mpv_observe_property(p.mpv, 6, "mute", .FLAG)
	_ = mpv_observe_property(p.mpv, 7, "eof-reached", .FLAG)

	api_type := MPV_RENDER_API_TYPE_SW
	params := [?]Mpv_Render_Param{
		{type = .API_TYPE, data = rawptr(api_type)},
		{type = .INVALID, data = nil},
	}
	if rc := mpv_render_context_create(&p.rctx, p.mpv, &params[0]); rc < 0 {
		fmt.eprintfln("tabmaster: mpv_render_context_create(sw) failed: %s", mpv_error_string(rc))
		mpv_terminate_destroy(p.mpv)
		p.mpv = nil
		return false
	}
	mpv_render_context_set_update_callback(p.rctx, mpv_update_cb, p)

	buf_bytes, alloc_err := mem.alloc_bytes(VIDEO_STRIDE * VIDEO_H, 64)
	if alloc_err != .None {
		fmt.eprintln("tabmaster: failed to allocate video frame buffer")
		player_shutdown(p, a)
		return false
	}
	p.frame_buf = buf_bytes
	for i := 0; i < len(p.frame_buf); i += 4 {
		p.frame_buf[i + 0] = 8
		p.frame_buf[i + 1] = 9
		p.frame_buf[i + 2] = 11
		p.frame_buf[i + 3] = 255
	}

	if a.backend == .GPU {
		dev := a.gpu.dev
		p.gpu_tex = vsg.make_texture(dev, VIDEO_W, VIDEO_H, .R8G8B8A8_UNORM, {.SAMPLER}, 1)
		p.gpu_xfer = sdl.CreateGPUTransferBuffer(dev, {usage = .UPLOAD, size = u32(VIDEO_STRIDE * VIDEO_H)})
		if p.gpu_tex != nil {
			p.video_img = ui.image_register_external(a.ctx, u64(uintptr(p.gpu_tex)), VIDEO_W, VIDEO_H, flip_y = false, nearest = false)
			player_upload_frame(p, a)
		}
	} else {
		tex: u32
		gl.GenTextures(1, &tex)
		gl.BindTexture(gl.TEXTURE_2D, tex)
		gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR)
		gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR)
		gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
		gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
		gl.PixelStorei(gl.UNPACK_ALIGNMENT, 4)
		gl.TexImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, VIDEO_W, VIDEO_H, 0, gl.RGBA, gl.UNSIGNED_BYTE, raw_data(p.frame_buf))
		p.gl_tex = tex
		p.video_img = ui.image_register_external(a.ctx, u64(tex), VIDEO_W, VIDEO_H, flip_y = false, nearest = false)
	}

	p.init_ok = true
	return true
}

player_shutdown :: proc(p: ^Player, a: ^app.App) {
	if p.rctx != nil {
		mpv_render_context_set_update_callback(p.rctx, nil, nil)
		mpv_render_context_free(p.rctx)
		p.rctx = nil
	}
	if p.mpv != nil {
		mpv_terminate_destroy(p.mpv)
		p.mpv = nil
	}
	if a != nil && a.backend == .GPU && a.gpu.dev != nil {
		_ = sdl.WaitForGPUIdle(a.gpu.dev)
		if p.gpu_tex != nil {
			sdl.ReleaseGPUTexture(a.gpu.dev, p.gpu_tex)
			p.gpu_tex = nil
		}
		if p.gpu_xfer != nil {
			sdl.ReleaseGPUTransferBuffer(a.gpu.dev, p.gpu_xfer)
			p.gpu_xfer = nil
		}
	} else if p.gl_tex != 0 {
		tex := p.gl_tex
		gl.DeleteTextures(1, &tex)
		p.gl_tex = 0
	}
	if len(p.frame_buf) > 0 {
		mem.free_bytes(p.frame_buf)
		p.frame_buf = nil
	}
	delete(p.loaded_path)
	p.loaded_path = ""
	p.init_ok = false
}

@(private)
player_upload_frame :: proc(p: ^Player, a: ^app.App) {
	if a == nil || len(p.frame_buf) < VIDEO_STRIDE * VIDEO_H {
		return
	}
	if a.backend == .GPU {
		if p.gpu_tex == nil || p.gpu_xfer == nil || a.gpu.dev == nil {
			return
		}
		dev := a.gpu.dev
		dst := sdl.MapGPUTransferBuffer(dev, p.gpu_xfer, true)
		if dst == nil {
			return
		}
		copy((cast([^]u8)dst)[:VIDEO_STRIDE * VIDEO_H], p.frame_buf[:VIDEO_STRIDE * VIDEO_H])
		sdl.UnmapGPUTransferBuffer(dev, p.gpu_xfer)
		cmd := sdl.AcquireGPUCommandBuffer(dev)
		if cmd == nil {
			return
		}
		cp := sdl.BeginGPUCopyPass(cmd)
		sdl.UploadToGPUTexture(
			cp,
			{transfer_buffer = p.gpu_xfer, pixels_per_row = VIDEO_W, rows_per_layer = VIDEO_H},
			{texture = p.gpu_tex, w = VIDEO_W, h = VIDEO_H, d = 1},
			false,
		)
		sdl.EndGPUCopyPass(cp)
		_ = sdl.SubmitGPUCommandBuffer(cmd)
	} else if p.gl_tex != 0 {
		gl.BindTexture(gl.TEXTURE_2D, p.gl_tex)
		gl.PixelStorei(gl.UNPACK_ALIGNMENT, 4)
		gl.TexSubImage2D(gl.TEXTURE_2D, 0, 0, 0, VIDEO_W, VIDEO_H, gl.RGBA, gl.UNSIGNED_BYTE, raw_data(p.frame_buf))
	}
}

player_load_file :: proc(p: ^Player, path: string, start_pos: f64 = 0, speed: f64 = 1.0) {
	if p.mpv == nil || path == "" {
		return
	}
	cpath := strings.clone_to_cstring(path, context.temp_allocator)
	args := [?]cstring{"loadfile", cpath, "replace", nil}
	_ = mpv_command(p.mpv, &args[0])
	delete(p.loaded_path)
	p.loaded_path = strings.clone(path)
	p.loaded = true
	p.has_video_frame = false
	p.eof = false
	p.pos_sec = max(0.0, start_pos)
	if speed >= 0.25 && speed <= 2.0 {
		player_set_speed(p, speed)
	}
	if start_pos > 0.1 {
		player_seek_abs(p, start_pos)
	}
	player_set_paused(p, false)
}

player_stop :: proc(p: ^Player) {
	if p.mpv != nil {
		args := [?]cstring{"stop", nil}
		_ = mpv_command(p.mpv, &args[0])
	}
	p.loaded = false
	p.has_video_frame = false
	p.pos_sec = 0
	p.duration_sec = 0
	p.paused = true
	delete(p.loaded_path)
	p.loaded_path = ""
}

player_set_paused :: proc(p: ^Player, paused: bool) {
	p.paused = paused
	if p.mpv == nil {
		return
	}
	flag: c.int = paused ? 1 : 0
	_ = mpv_set_property(p.mpv, "pause", .FLAG, &flag)
}

player_toggle_pause :: proc(p: ^Player) {
	player_set_paused(p, !p.paused)
}

player_seek_abs :: proc(p: ^Player, sec: f64) {
	target := max(0.0, sec)
	if p.duration_sec > 0 {
		target = min(target, p.duration_sec)
	}
	p.pos_sec = target
	if p.mpv == nil || !p.loaded {
		return
	}
	sstr := strings.clone_to_cstring(fmt.tprintf("%.3f", target), context.temp_allocator)
	args := [?]cstring{"seek", sstr, "absolute", "exact", nil}
	_ = mpv_command_async(p.mpv, 0, &args[0])
}

player_seek_rel :: proc(p: ^Player, delta_sec: f64) {
	if p.mpv != nil && p.loaded {
		sstr := strings.clone_to_cstring(fmt.tprintf("%.3f", delta_sec), context.temp_allocator)
		args := [?]cstring{"seek", sstr, "relative", "exact", nil}
		_ = mpv_command_async(p.mpv, 0, &args[0])
		p.pos_sec = max(0.0, p.pos_sec + delta_sec)
	}
}

player_frame_step :: proc(p: ^Player, forward: bool) {
	if p.mpv == nil || !p.loaded {
		return
	}
	cmd: cstring = forward ? "frame-step" : "frame-back-step"
	args := [?]cstring{cmd, nil}
	_ = mpv_command_async(p.mpv, 0, &args[0])
	p.paused = true
}

step_speed :: proc(cur: f64, delta: f64) -> f64 {
	return clamp(math.round((cur + delta) * 100.0) / 100.0, 0.25, 2.0)
}

player_set_speed :: proc(p: ^Player, spd: f64) {
	clamped := clamp(math.round(spd * 100.0) / 100.0, 0.25, 2.0)
	p.speed = clamped
	if p.mpv == nil {
		return
	}
	v := c.double(clamped)
	_ = mpv_set_property(p.mpv, "speed", .DOUBLE, &v)
}

player_adjust_volume :: proc(p: ^Player, delta: f64) {
	p.volume = clamp(p.volume + delta, 0.0, 150.0)
	if p.mpv == nil {
		return
	}
	v := c.double(p.volume)
	_ = mpv_set_property(p.mpv, "volume", .DOUBLE, &v)
}

player_toggle_mute :: proc(p: ^Player) {
	p.muted = !p.muted
	if p.mpv == nil {
		return
	}
	flag: c.int = p.muted ? 1 : 0
	_ = mpv_set_property(p.mpv, "mute", .FLAG, &flag)
}

player_apply_loop_actions :: proc(p: ^Player, act: Loop_Tick_Actions) {
	if act.should_set_speed {
		player_set_speed(p, act.target_speed)
	}
	if act.should_pause {
		player_set_paused(p, true)
	}
	if act.should_seek {
		player_seek_abs(p, act.seek_sec)
	}
	if act.should_unpause {
		player_set_paused(p, false)
	}
}

player_update :: proc(p: ^Player, a: ^app.App, dt: f64, bookmarks: []Bookmark, default_interval: f64) -> (wrapped: bool) {
	if p.mpv != nil {
		for {
			ev := mpv_wait_event(p.mpv, 0)
			if ev == nil || ev.event_id == .NONE {
				break
			}
			#partial switch ev.event_id {
			case .FILE_LOADED:
				p.loaded = true
				p.eof = false
			case .END_FILE:
				p.eof = true
			case .PROPERTY_CHANGE:
				prop := cast(^Mpv_Event_Property)ev.data
				if prop == nil || prop.data == nil {
					continue
				}
				name := string(prop.name)
				switch name {
				case "time-pos":
					if prop.format == .DOUBLE {
						p.pos_sec = f64((cast(^c.double)prop.data)^)
					}
				case "duration":
					if prop.format == .DOUBLE {
						p.duration_sec = f64((cast(^c.double)prop.data)^)
					}
				case "pause":
					if prop.format == .FLAG {
						p.paused = (cast(^c.int)prop.data)^ != 0
					}
				case "speed":
					if prop.format == .DOUBLE {
						p.speed = f64((cast(^c.double)prop.data)^)
					}
				case "volume":
					if prop.format == .DOUBLE {
						p.volume = f64((cast(^c.double)prop.data)^)
					}
				case "mute":
					if prop.format == .FLAG {
						p.muted = (cast(^c.int)prop.data)^ != 0
					}
				case "eof-reached":
					if prop.format == .FLAG {
						p.eof = (cast(^c.int)prop.data)^ != 0
					}
				}
			}
		}

		// Render new video frame if dirty
		if p.rctx != nil && sync.atomic_exchange(&p.frame_dirty, false) {
			flags := mpv_render_context_update(p.rctx)
			if (flags & MPV_RENDER_UPDATE_FRAME) != 0 {
				sz := [2]c.int{VIDEO_W, VIDEO_H}
				fmt_str := cstring("rgb0")
				stride := c.size_t(VIDEO_STRIDE)
				block: c.int = 0
				rparams := [?]Mpv_Render_Param{
					{type = .SW_SIZE, data = &sz[0]},
					{type = .SW_FORMAT, data = rawptr(fmt_str)},
					{type = .SW_STRIDE, data = &stride},
					{type = .SW_POINTER, data = raw_data(p.frame_buf)},
					{type = .BLOCK_FOR_TARGET_TIME, data = &block},
					{type = .INVALID, data = nil},
				}
				if mpv_render_context_render(p.rctx, &rparams[0]) >= 0 {
					// SW rgb0 leaves byte 3 undefined; set opaque alpha = 255
					for i := 3; i < VIDEO_STRIDE * VIDEO_H; i += 4 {
						p.frame_buf[i] = 255
					}
					player_upload_frame(p, a)
					p.has_video_frame = true
				}
			}
		}
	}

	act := loop_tick(&p.loop, p.pos_sec, p.paused, dt, bookmarks, default_interval)
	player_apply_loop_actions(p, act)
	return act.loop_wrapped
}
