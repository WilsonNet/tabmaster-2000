package tabmaster

import "core:fmt"
import "core:strings"
import ui "vinland:vui"
import "vinland:vui/app"

Ruler_Draw_Data :: struct {
	duration_sec:   f64,
	pos_sec:        f64,
	has_a:          bool,
	has_b:          bool,
	a_sec:          f64,
	b_sec:          f64,
	loop_enabled:   bool,
	breathing:      bool,
	breath_frac:    f32,
	active_bm_idx:  int,
	bookmarks:      []Bookmark,
	col_track:      ui.Color,
	col_track_fill: ui.Color,
	col_bm:         ui.Color,
	col_bm_active:  ui.Color,
	col_loop_fill:  ui.Color,
	col_accent:     ui.Color,
	col_ink:        ui.Color,
	col_muted:      ui.Color,
	col_breath:     ui.Color,
	col_border:     ui.Color,
}

draw_practice_ruler :: proc(ctx: ^ui.Context, r: ui.Rect, data: rawptr) {
	d := cast(^Ruler_Draw_Data)data
	if d == nil || r.w <= 8 || r.h <= 8 {
		return
	}
	dur := d.duration_sec > 1.0 ? d.duration_sec : 212.0
	pad_x: f32 = 8
	track_x := r.x + pad_x
	track_w := max(f32(10), r.w - pad_x * 2)

	// Lane 1 (top): Bookmark spans lane
	bm_y := r.y + 4
	bm_h: f32 = 10
	ui.draw_rect(ctx, {track_x, bm_y, track_w, bm_h}, d.col_track, 3)

	for bm, i in d.bookmarks {
		x0 := track_x + f32(clamp(bm.start_sec / dur, 0.0, 1.0)) * track_w
		x1 := track_x + f32(clamp(bm.end_sec / dur, 0.0, 1.0)) * track_w
		bw := max(f32(4), x1 - x0)
		is_act := i == d.active_bm_idx
		col := is_act ? d.col_bm_active : d.col_bm
		ui.draw_rect(ctx, {x0, bm_y + 1, bw, bm_h - 2}, col, 2)
		ui.draw_rect(ctx, {x0, bm_y, 2, bm_h}, is_act ? d.col_ink : d.col_accent, 1)
	}

	// Lane 2 (middle): Main scrub timeline + A-B loop bracket
	bar_y := r.y + 20
	bar_h: f32 = 9
	ui.draw_rect(ctx, {track_x, bar_y, track_w, bar_h}, d.col_track, 4.5)

	pos_frac := f32(clamp(d.pos_sec / dur, 0.0, 1.0))
	if pos_frac > 0 {
		ui.draw_rect(ctx, {track_x, bar_y, pos_frac * track_w, bar_h}, d.col_track_fill, 4.5)
	}

	if d.has_a {
		ax := track_x + f32(clamp(d.a_sec / dur, 0.0, 1.0)) * track_w
		if d.has_b && d.b_sec > d.a_sec {
			bx := track_x + f32(clamp(d.b_sec / dur, 0.0, 1.0)) * track_w
			lw := max(f32(3), bx - ax)
			ui.draw_rect(ctx, {ax, bar_y - 2, lw, bar_h + 4}, d.col_loop_fill, 3)
			cap_col := d.loop_enabled ? d.col_accent : d.col_muted
			ui.draw_rect(ctx, {ax - 1, bar_y - 4, 3, bar_h + 8}, cap_col, 1)
			ui.draw_rect(ctx, {bx - 2, bar_y - 4, 3, bar_h + 8}, cap_col, 1)
		} else {
			ui.draw_rect(ctx, {ax - 1, bar_y - 4, 3, bar_h + 8}, d.col_accent, 1)
		}
	}

	px := track_x + pos_frac * track_w
	ui.draw_rect(ctx, {px - 1.5, bm_y - 1, 3, (bar_y + bar_h + 3) - (bm_y - 1)}, d.col_ink, 1.5)
	ui.draw_circle(ctx, {px, bar_y + bar_h * 0.5}, 5.5, d.col_ink)
	ui.draw_circle(ctx, {px, bar_y + bar_h * 0.5}, 2.5, d.col_accent)

	// Lane 3 (bottom): Breath Countdown Strip
	br_y := r.y + 36
	br_h: f32 = 4
	ui.draw_rect(ctx, {track_x, br_y, track_w, br_h}, d.col_border, 2)
	if d.breathing {
		bf := clamp(d.breath_frac, 0.0, 1.0)
		ui.draw_rect(ctx, {track_x, br_y, bf * track_w, br_h}, d.col_breath, 2)
	}
}

build_ui :: proc(a: ^app.App) {
	is_wide := a.logical.x >= 960
	is_narrow := a.logical.x < 480

	if ui.div("flex h-full flex-col bg-canvas text-ink select-none") {
		render_top_bar(a)

		if is_wide {
			// Wide desktop: Player stage + controls on left, hideable Bookmarks rail on right
			if ui.div("flex min-h-0 flex-1 bg-canvas") {
				if ui.div("flex min-w-0 flex-1 flex-col") {
					render_video_stage(a, true)
					if s.player.loop.phase == .Breathing {
						render_breath_banner()
					}
					render_loop_ruler_bar()
					render_transport_deck(true, false)
				}
				if s.bookmarks_open {
					render_bookmarks_panel(true, false)
				}
			}
		} else {
			// Compact 1/3 split: Video -> Breath -> Ruler -> 2-Row Controls -> hideable Bookmarks
			if ui.div("flex min-h-0 flex-1 flex-col bg-canvas") {
				render_video_stage(a, !s.bookmarks_open)
				if s.player.loop.phase == .Breathing {
					render_breath_banner()
				}
				render_loop_ruler_bar()
				render_transport_deck(false, is_narrow)
				if s.bookmarks_open {
					render_bookmarks_panel(false, is_narrow)
				}
			}
		}

		render_status_bar()
	}

	if s.library_open {
		render_library_drawer()
	}

	if s.modal == .Help {
		render_help_overlay()
	} else if s.modal == .Add_Url {
		render_add_url_overlay()
	} else if s.modal == .Bookmark_Edit {
		render_bookmark_overlay()
	}
}

render_top_bar :: proc(a: ^app.App) {
	_ = a
	if ui.div("flex h-10 shrink-0 items-center justify-between gap-2 border-b border-border bg-shell px-3") {
		if ui.div("flex min-w-0 flex-1 items-center gap-2") {
			ui.icon(s.logo_icon, "size-5 shrink-0 text-accent")

			lib_cls := ui.cx(
				"shrink-0 whitespace-nowrap rounded px-2 py-1 font-mono text-[11px] font-semibold ring-1 transition-colors",
				s.library_open ? "bg-accent text-shell ring-accent" : "bg-surface text-ink ring-border hover:ring-accent/60",
			)
			if ui.button(fmt.tprintf("Lib [1] · %d", len(s.lib.videos)), lib_cls) {
				set_library_open(!s.library_open)
			}

			if v := active_video_ptr(); v != nil {
				ui.text(v.folder, "hidden sm:inline shrink-0 rounded bg-surface-hi px-1.5 py-0.5 font-mono text-[10px] text-accent")
				ui.text(v.title, "min-w-0 flex-1 truncate text-xs font-medium text-ink")
			} else {
				ui.text("No video selected", "min-w-0 flex-1 truncate text-xs text-ink-muted")
			}
		}

		if ui.div("flex shrink-0 items-center gap-1.5") {
			dl_st, _, dl_pct, _ := yt_snapshot(&s.yt, context.temp_allocator)
			if dl_st == .Fetching_Meta || dl_st == .Downloading {
				if ui.div("flex items-center gap-1.5 rounded bg-accent-soft px-2 py-1 ring-1 ring-accent/40") {
					ui.el("size-1.5 rounded-full bg-accent animate-pulse")
					msg := dl_st == .Fetching_Meta ? "yt-dlp..." : fmt.tprintf("%.0f%%", dl_pct)
					ui.text(msg, "font-mono text-[11px] font-medium tabular-nums text-accent")
				}
			}

			bm_cls := ui.cx(
				"whitespace-nowrap rounded px-2 py-1 font-mono text-[11px] font-medium ring-1 transition-colors",
				s.bookmarks_open ? "bg-surface text-ink ring-border hover:ring-accent/50" : "bg-canvas text-ink-muted ring-border hover:text-ink",
			)
			if ui.button("Bm [B]", bm_cls) {
				set_bookmarks_open(!s.bookmarks_open)
			}

			if ui.button("F1 Help", "whitespace-nowrap rounded bg-surface-hi px-2 py-1 font-mono text-[11px] font-medium text-ink ring-1 ring-border hover:ring-accent/50") {
				s.modal = s.modal == .Help ? .None : .Help
			}
		}
	}
}

render_video_stage :: proc(a: ^app.App, expand_stage: bool) {
	v := active_video_ptr()
	focused := s.pane == .Player && !s.library_open
	stage_cls := ui.cx(
		expand_stage ? "relative flex min-h-0 flex-1 w-full items-center justify-center bg-stage p-2" : "relative flex w-full shrink-0 items-center justify-center bg-stage",
		focused ? "ring-1 ring-inset ring-accent/40" : "",
	)

	if ui.div(stage_cls) {
		if !expand_stage {
			stage_h := clamp(a.logical.x * 9.0 / 16.0, 220.0, max(230.0, a.logical.y * 0.48))
			ui.style().height = ui.px(stage_h)
		}

		if s.player.has_video_frame && s.player.video_img != 0 {
			ui.image(s.player.video_img, "h-full w-full object-contain")
		} else if v != nil {
			fpath, local_exists := video_file_path(s.cache_dir, v^, context.temp_allocator)
			dl_st, dl_id, dl_pct, dl_line := yt_snapshot(&s.yt, context.temp_allocator)
			is_dl := (dl_st == .Downloading || dl_st == .Fetching_Meta) && dl_id == v.id

			if ui.div("mx-3 flex w-full max-w-[420px] flex-col items-start gap-2 rounded-lg border border-border bg-surface p-4") {
				if ui.div("flex w-full items-center gap-2") {
					ui.icon(s.logo_icon, "size-5 shrink-0 text-accent")
					ui.text(v.title, "min-w-0 flex-1 truncate text-sm font-semibold text-ink")
				}
				ui.text(fmt.tprintf("%s · %s", v.channel != "" ? v.channel : "YouTube", format_time(v.duration_sec)), "font-mono text-[11px] text-ink-muted")

				if is_dl {
					if ui.div("flex w-full flex-col gap-1.5 pt-1") {
						ui.text(dl_line != "" ? dl_line : "Downloading...", "font-mono text-xs text-accent")
						if ui.div("h-2 w-full overflow-hidden rounded-full bg-canvas") {
							ui.el("h-full rounded-full bg-accent")
							ui.last_style().width = ui.pct(clamp(dl_pct, 2, 100))
						}
					}
				} else if local_exists {
					ui.text(fmt.tprintf("Ready: %s", fpath), "truncate w-full font-mono text-[11px] text-ok")
					if ui.button("Load in Player [Enter]", "mt-0.5 rounded-md bg-accent px-3 py-1.5 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
						player_load_file(&s.player, fpath, v.last_pos_sec, v.last_speed)
					}
				} else {
					ui.text("Not cached locally yet. URL + bookmarks stay in library.json.", "text-xs leading-snug text-ink-muted")
					ui.text(fmt.tprintf("Cache: %s", fpath), "truncate w-full font-mono text-[11px] text-ink-dim")
					if ui.div("flex items-center gap-2 pt-0.5") {
						if ui.button("Download & Play [Enter]", "whitespace-nowrap rounded-md bg-accent px-3 py-1.5 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
							download_selected_video(auto_play = true)
						}
						if ui.button("Download [d]", "whitespace-nowrap rounded-md bg-surface-hi px-2.5 py-1.5 font-mono text-xs text-ink ring-1 ring-border hover:ring-accent/50") {
							download_selected_video(auto_play = false)
						}
					}
				}
			}
		} else {
			if ui.div("mx-3 flex w-full max-w-[360px] flex-col items-start gap-2 rounded-lg border border-border bg-surface p-4") {
				ui.text("Empty Practice Library", "text-sm font-semibold text-ink")
				ui.text("Add a YouTube guitar tab URL or open the Library drawer [1].", "text-xs leading-snug text-ink-muted")
				if ui.button("+ Add YouTube URL [a]", "mt-1 rounded-md bg-accent px-3 py-1.5 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
					open_add_url_modal()
				}
			}
		}
	}
}

render_breath_banner :: proc() {
	if ui.div("flex shrink-0 items-center justify-between gap-3 border-t border-breath bg-shell px-3 py-1.5") {
		if ui.div("flex min-w-0 items-center gap-2.5") {
			ui.el("size-2 shrink-0 rounded-full bg-breath animate-pulse")
			if ui.div("flex min-w-0 flex-col") {
				ui.text("BREATHE · HANDS READY", "whitespace-nowrap font-mono text-[10px] font-semibold tracking-wider text-breath")
				bms := active_bookmarks()
				if s.player.loop.active_bookmark_idx >= 0 && s.player.loop.active_bookmark_idx < len(bms) {
					bm := bms[s.player.loop.active_bookmark_idx]
					ui.text(fmt.tprintf("Next: %s · %.2fx", bm.label, s.player.speed), "truncate text-xs text-ink")
				} else {
					ui.text(fmt.tprintf("Next rep at %s · %.2fx", format_time(s.player.loop.a_sec), s.player.speed), "truncate text-xs text-ink")
				}
			}
		}
		if ui.div("flex shrink-0 items-center gap-2.5") {
			ui.text(fmt.tprintf("%.1fs", max(0.0, s.player.loop.breath_remaining)), "font-mono text-lg font-bold tabular-nums text-breath")
			if ui.button("Go [Spc]", "whitespace-nowrap rounded bg-surface-hi px-2.5 py-1 font-mono text-[11px] text-ink ring-1 ring-border hover:ring-accent/60") {
				if loop_skip_breath(&s.player.loop) {
					player_set_paused(&s.player, false)
				}
			}
		}
	}
}

render_loop_ruler_bar :: proc() {
	v := active_video_ptr()
	dur := s.player.duration_sec > 1.0 ? s.player.duration_sec : (v != nil && v.duration_sec > 1.0 ? v.duration_sec : 212.0)

	if ui.div("flex h-[68px] shrink-0 flex-col justify-between border-t border-border bg-surface px-3 py-1.5") {
		if ui.div("flex items-center justify-between gap-2") {
			if ui.div("flex min-w-0 items-center gap-2 overflow-hidden") {
				ui.text(
					fmt.tprintf("%s / %s", format_time(s.player.pos_sec, true), format_time(dur, false)),
					"shrink-0 whitespace-nowrap font-mono text-[11px] font-medium tabular-nums text-ink",
				)
				if s.player.loop.has_a {
					ab_str := s.player.loop.has_b ? fmt.tprintf("A %s · B %s", format_time(s.player.loop.a_sec, true), format_time(s.player.loop.b_sec, true)) : fmt.tprintf("A %s", format_time(s.player.loop.a_sec, true))
					ui.text(ab_str, "truncate rounded bg-accent-soft px-1.5 py-0.5 font-mono text-[10px] tabular-nums text-accent")
				} else {
					ui.text("[i] A · [o] B", "truncate font-mono text-[10px] text-ink-muted")
				}
			}
			if s.player.loop.enabled {
				ui.text(fmt.tprintf("Rep #%d", s.player.loop.rep_count + 1), "shrink-0 whitespace-nowrap font-mono text-[10px] tabular-nums text-accent")
			}
		}

		ctx := ui.ctx_get()
		rd := new(Ruler_Draw_Data, context.temp_allocator)
		rd.duration_sec = dur
		rd.pos_sec = s.player.pos_sec
		rd.has_a = s.player.loop.has_a
		rd.has_b = s.player.loop.has_b
		rd.a_sec = s.player.loop.a_sec
		rd.b_sec = s.player.loop.b_sec
		rd.loop_enabled = s.player.loop.enabled
		rd.breathing = s.player.loop.phase == .Breathing
		rd.breath_frac = s.player.loop.rest_interval_sec > 0.05 ? f32(s.player.loop.breath_remaining / s.player.loop.rest_interval_sec) : 0
		rd.active_bm_idx = s.player.loop.active_bookmark_idx
		rd.bookmarks = active_bookmarks()
		rd.col_track = ctx.theme.colors["canvas"].dark
		rd.col_track_fill = ctx.theme.colors["surface-hi"].dark
		rd.col_bm = ui.Color{0.90, 0.60, 0.22, 0.35}
		rd.col_bm_active = ui.Color{0.90, 0.60, 0.22, 0.85}
		rd.col_loop_fill = ui.Color{0.90, 0.60, 0.22, 0.22}
		rd.col_accent = ctx.theme.colors["accent"].dark
		rd.col_ink = ctx.theme.colors["ink"].dark
		rd.col_muted = ctx.theme.colors["ink-muted"].dark
		rd.col_breath = ctx.theme.colors["breath"].dark
		rd.col_border = ctx.theme.colors["border"].dark

		ui.canvas("h-[42px] w-full cursor-pointer", draw_practice_ruler, rd)
		r: ui.Rect
		if ln := ui.last(); ln != nil {
			r = ui.rect_of(ln.id)
		}
		if ui.last_clicked() || (ui.hovered() && .Left in ctx.input.buttons) {
			if r.w > 16 {
				frac := f64(clamp((ctx.input.mouse.x - (r.x + 8)) / (r.w - 16), 0.0, 1.0))
				player_seek_abs(&s.player, frac * dur)
			}
		}
	}
}

render_speed_control :: proc() {
	shift := .Shift in ui.ctx_get().input.mods
	if ui.div("flex shrink-0 items-center gap-0.5 rounded bg-surface px-2 py-0.5 ring-1 ring-border") {
		ui.text("Speed", "mr-1 whitespace-nowrap font-mono text-[10px] text-ink-muted")
		if ui.button("[", "whitespace-nowrap rounded px-1.5 py-0.5 font-mono text-[11px] text-ink-dim hover:bg-surface-hi hover:text-ink") {
			adjust_speed(-0.10)
		}
		if ui.button(shift ? "_" : "-", "whitespace-nowrap rounded px-1.5 py-0.5 font-mono text-[11px] text-ink-muted hover:bg-surface-hi hover:text-ink") {
			adjust_speed(shift ? -0.01 : -0.05)
		}
		ui.text(fmt.tprintf("%.2fx", s.player.speed), "whitespace-nowrap px-1 font-mono text-[11px] font-semibold tabular-nums text-ink")
		if ui.button(shift ? "+" : "=", "whitespace-nowrap rounded px-1.5 py-0.5 font-mono text-[11px] text-ink-muted hover:bg-surface-hi hover:text-ink") {
			adjust_speed(shift ? 0.01 : 0.05)
		}
		if ui.button("]", "whitespace-nowrap rounded px-1.5 py-0.5 font-mono text-[11px] text-ink-dim hover:bg-surface-hi hover:text-ink") {
			adjust_speed(0.10)
		}
		if ui.button("1x", "ml-0.5 whitespace-nowrap rounded bg-canvas px-1.5 py-0.5 font-mono text-[10px] text-ink-muted hover:text-ink") {
			reset_speed()
		}
	}
}

render_rest_control :: proc() {
	if ui.div("flex shrink-0 items-center gap-1 rounded bg-surface px-2 py-0.5 ring-1 ring-border") {
		ui.text("Rest", "whitespace-nowrap font-mono text-[10px] text-ink-muted")
		if ui.button("r-", "whitespace-nowrap rounded px-1.5 py-0.5 font-mono text-[11px] text-ink-muted hover:bg-surface-hi hover:text-ink") {
			adjust_rest_interval(-1.0)
		}
		ui.text(fmt.tprintf("%.0fs", s.player.loop.rest_interval_sec), "whitespace-nowrap px-1 font-mono text-[11px] font-semibold tabular-nums text-breath")
		if ui.button("R+", "whitespace-nowrap rounded px-1.5 py-0.5 font-mono text-[11px] text-ink-muted hover:bg-surface-hi hover:text-ink") {
			adjust_rest_interval(1.0)
		}
	}
}

render_playback_cluster :: proc(is_narrow: bool) {
	play_lbl := s.player.paused ? "Play" : "Pause"
	play_cls := is_narrow ? "w-[56px] text-center whitespace-nowrap rounded-md bg-accent px-1.5 py-1 font-mono text-[11px] font-semibold text-shell hover:bg-accent-hi" : "w-[62px] text-center whitespace-nowrap rounded-md bg-accent px-2 py-1 font-mono text-[11px] font-semibold text-shell hover:bg-accent-hi"
	if ui.button(play_lbl, play_cls) {
		if s.player.loop.phase == .Breathing {
			if loop_skip_breath(&s.player.loop) {
				player_set_paused(&s.player, false)
			}
		} else if s.player.loaded {
			player_toggle_pause(&s.player)
		} else {
			download_selected_video(auto_play = true)
		}
	}
	seek_pad := is_narrow ? "px-1.5" : "px-1.5"
	if ui.button("-5s", ui.cx("whitespace-nowrap rounded bg-surface py-1 font-mono text-[11px] text-ink-muted ring-1 ring-border hover:text-ink", seek_pad)) {
		player_seek_rel(&s.player, -5.0)
	}
	if ui.button("+5s", ui.cx("whitespace-nowrap rounded bg-surface py-1 font-mono text-[11px] text-ink-muted ring-1 ring-border hover:text-ink", seek_pad)) {
		player_seek_rel(&s.player, 5.0)
	}
	loop_cls := ui.cx(
		"ml-0.5 whitespace-nowrap rounded px-2 py-1 font-mono text-[11px] font-medium ring-1 transition-colors",
		s.player.loop.enabled ? "bg-accent-soft text-accent ring-accent" : "bg-surface text-ink-muted ring-border hover:text-ink",
	)
	if ui.button(s.player.loop.enabled ? "Loop ON [t]" : "Loop [t]", loop_cls) {
		_ = loop_toggle(&s.player.loop)
	}
	mode_lbl := s.player.loop.mode == .Cycle_All ? "Cycle [T]" : "Single [T]"
	mode_cls := ui.cx(
		"whitespace-nowrap rounded px-2 py-1 font-mono text-[11px] ring-1 transition-colors",
		s.player.loop.mode == .Cycle_All ? "bg-surface-hi text-accent ring-accent/50" : "bg-surface text-ink-muted ring-border hover:text-ink",
	)
	if ui.button(mode_lbl, mode_cls) {
		s.player.loop.mode = s.player.loop.mode == .Single ? .Cycle_All : .Single
	}
}

render_transport_deck :: proc(is_wide, is_narrow: bool) {
	if is_wide {
		if ui.div("flex h-[50px] shrink-0 items-center justify-between gap-2 border-t border-border bg-shell px-3") {
			if ui.div("flex items-center gap-1") {
				render_playback_cluster(false)
			}
			render_speed_control()
			if ui.div("flex items-center gap-1.5") {
				render_rest_control()
				vol_lbl := s.player.muted ? "Mute" : fmt.tprintf("%.0f%%", s.player.volume)
				if ui.button(vol_lbl, "whitespace-nowrap rounded bg-surface px-2 py-1 font-mono text-[11px] tabular-nums text-ink-muted ring-1 ring-border hover:text-ink") {
					player_toggle_mute(&s.player)
				}
			}
		}
		return
	}

	if ui.div("flex shrink-0 flex-col gap-1.5 border-t border-border bg-shell px-3 py-2") {
		// Row 1: Playback, Seek, Loop, Mode, Mute
		if ui.div("flex w-full flex-wrap items-center justify-between gap-1") {
			if ui.div("flex flex-wrap items-center gap-1") {
				render_playback_cluster(is_narrow)
			}
			vol_lbl := s.player.muted ? "Mute" : fmt.tprintf("%.0f%%", s.player.volume)
			if ui.button(vol_lbl, "whitespace-nowrap rounded bg-surface px-2 py-1 font-mono text-[11px] tabular-nums text-ink-muted ring-1 ring-border hover:text-ink") {
				player_toggle_mute(&s.player)
			}
		}

		// Row 2: Speed + Breath Rest
		if ui.div("flex w-full items-center justify-between gap-2") {
			render_speed_control()
			render_rest_control()
		}
	}
}

render_bm_reorder_btn :: proc(id_key: string, icon: ui.Icon, enabled: bool) -> bool {
	ui.push_id(id_key)
	defer ui.pop_id()
	cls := enabled \
		? "cursor-pointer flex size-5 items-center justify-center rounded bg-canvas text-ink-muted ring-1 ring-border hover:text-ink hover:ring-accent/50" \
		: "flex size-5 items-center justify-center rounded bg-canvas/40 text-ink-dim opacity-35"
	flags := enabled ? ui.Elem_Flags{.Focusable} : ui.Elem_Flags{.Disabled}
	btn_clicked := false
	if ui.div(cls, flags) {
		ui.icon(icon, "size-3")
		btn_clicked = ui.clicked()
	}
	return btn_clicked
}

render_bookmarks_panel :: proc(is_wide, is_narrow: bool) {
	focused := s.pane == .Bookmarks && !s.library_open
	bms := active_bookmarks()
	panel_cls := ui.cx(
		is_wide ? "flex w-[336px] shrink-0 flex-col border-l bg-canvas" : "flex min-h-0 flex-1 flex-col border-t bg-canvas",
		focused ? "border-accent/60" : "border-border",
	)
	if ui.div(panel_cls) {
		if ui.div("flex shrink-0 items-center justify-between gap-2 border-b border-border bg-shell px-3 py-1.5") {
			if ui.div("flex items-center gap-1.5") {
				if focused {
					ui.el("size-1.5 rounded-full bg-accent")
				}
				ui.text("Bookmarks", "text-xs font-semibold text-ink")
				ui.text(fmt.tprintf("%d", len(bms)), "rounded bg-surface px-1.5 py-0.5 font-mono text-[10px] tabular-nums text-ink-muted")
			}
			if ui.div("flex items-center gap-1") {
				if ui.button(s.player.loop.has_a ? fmt.tprintf("A %s", format_time(s.player.loop.a_sec)) : "A [i]", "whitespace-nowrap rounded bg-surface px-1.5 py-0.5 font-mono text-[10px] tabular-nums text-ink ring-1 ring-border hover:ring-accent/50") {
					loop_set_a(&s.player.loop, s.player.pos_sec)
				}
				if ui.button(s.player.loop.has_b ? fmt.tprintf("B %s", format_time(s.player.loop.b_sec)) : "B [o]", "whitespace-nowrap rounded bg-surface px-1.5 py-0.5 font-mono text-[10px] tabular-nums text-ink ring-1 ring-border hover:ring-accent/50") {
					loop_set_b(&s.player.loop, s.player.pos_sec)
				}
				if ui.button("Clr", "whitespace-nowrap rounded bg-surface px-1.5 py-0.5 font-mono text-[10px] text-ink-muted ring-1 ring-border hover:text-ink") {
					loop_clear(&s.player.loop)
				}
				if ui.button("+ [b]", "whitespace-nowrap rounded bg-surface-hi px-2 py-0.5 font-mono text-[10px] font-medium text-accent ring-1 ring-accent/40 hover:bg-accent hover:text-shell") {
					open_save_bookmark_modal(-1)
				}
			}
		}

		if ui.div("min-h-0 flex-1 overflow-y-auto p-2 flex flex-col gap-1") {
			if len(bms) == 0 {
				if ui.div("flex flex-col items-start gap-1 rounded-md border border-border bg-surface p-3") {
					ui.text("No sections bookmarked", "text-xs font-medium text-ink")
					ui.text("Mark start with [i], end with [o], then press [b] to save a practice loop.", "text-xs text-ink-muted")
				}
			} else {
				pending_move_idx := -1
				pending_move_delta := 0
				for bm, i in bms {
					ui.key(bm.id)
					is_sel := i == s.selected_bm_idx
					is_looping := s.player.loop.enabled && s.player.loop.active_bookmark_idx == i
					stacked_card := is_wide || is_narrow
					card_cls := ui.cx(
						stacked_card ? "flex w-full flex-col gap-1 rounded-md px-2.5 py-2 text-left transition-colors" : "flex w-full items-center justify-between gap-2 rounded-md px-2.5 py-2 text-left transition-colors",
						is_looping ? "bg-accent-soft ring-1 ring-accent" : (is_sel && focused ? "bg-surface ring-1 ring-accent/70" : "bg-surface/70 ring-1 ring-border hover:bg-surface"),
					)
					idx_cls := ui.cx("shrink-0 font-mono text-[10px] tabular-nums", is_looping ? "text-ink-muted" : "text-ink-dim")
					if ui.div(ui.cx("cursor-pointer", card_cls), {.Focusable}) {
						child_clicked := false
						if ui.div(stacked_card ? "flex w-full items-center gap-2" : "flex min-w-0 flex-1 items-center gap-2") {
							ui.text(fmt.tprintf("%d", i + 1), idx_cls)
							ui.text(bm.label, "min-w-0 flex-1 truncate text-xs font-medium text-ink")
							if is_looping {
								ui.text("LOOP", "shrink-0 rounded bg-accent px-1.5 py-0.5 font-mono text-[10px] font-semibold text-shell")
							}
						}
						if ui.div(stacked_card ? "flex w-full items-center justify-between gap-2 pl-4" : "flex shrink-0 items-center gap-1.5") {
							ui.text(fmt.tprintf("%s–%s", format_time_smart(bm.start_sec), format_time_smart(bm.end_sec)), "whitespace-nowrap font-mono text-[11px] tabular-nums text-ink-muted")
							if ui.div("flex items-center gap-1") {
								spd := bm.speed > 0 ? bm.speed : 1.0
								ui.text(fmt.tprintf("%.2fx", spd), "rounded bg-canvas px-1 py-0.5 font-mono text-[10px] tabular-nums text-accent")
								iv := bm.interval_sec >= 0 ? bm.interval_sec : s.lib.default_loop_interval_sec
								ui.text(fmt.tprintf("%.0fs", iv), "rounded bg-canvas px-1 py-0.5 font-mono text-[10px] tabular-nums text-ink-muted")
								if is_sel && len(bms) > 1 {
									can_up := i > 0
									can_dn := i + 1 < len(bms)
									if render_bm_reorder_btn("up", s.ic.chevron_up, can_up) {
										child_clicked = true
										if can_up {
											pending_move_idx = i
											pending_move_delta = -1
										}
									}
									if render_bm_reorder_btn("dn", s.ic.chevron_down, can_dn) {
										child_clicked = true
										if can_dn {
											pending_move_idx = i
											pending_move_delta = 1
										}
									}
								}
							}
						}
						if ui.clicked() && !child_clicked {
							set_library_open(false)
							s.pane = .Bookmarks
							activate_bookmark(i)
						}
					}
				}
				if pending_move_idx >= 0 && pending_move_delta != 0 {
					set_library_open(false)
					s.pane = .Bookmarks
					move_bookmark(pending_move_idx, pending_move_delta)
				}
			}
		}
	}
}

render_library_drawer :: proc() {
	// Scrim confined between top bar (40px) and status bar (24px)
	if ui.div("fixed top-10 bottom-6 inset-x-0 z-30 bg-black/60") {
		if ui.clicked() {
			set_library_open(false)
		}
	}

	// Inward slide-over Library drawer anchored between top bar and status bar
	if ui.div("fixed top-10 bottom-6 left-0 z-40 flex w-[320px] max-w-[88%] flex-col border-r border-accent/60 bg-shell shadow-2xl") {
		if ui.div("flex items-center justify-between border-b border-border px-3 py-2.5") {
			if ui.div("flex items-center gap-2") {
				ui.el("size-1.5 rounded-full bg-accent")
				ui.text("Library", "text-xs font-semibold text-ink")
				ui.text(fmt.tprintf("%d", len(s.lib.videos)), "rounded bg-surface px-1.5 py-0.5 font-mono text-[10px] tabular-nums text-ink-muted")
			}
			if ui.div("flex items-center gap-1.5") {
				if ui.button("+ Add [a]", "whitespace-nowrap rounded bg-accent px-2 py-1 font-mono text-[11px] font-semibold text-shell hover:bg-accent-hi") {
					open_add_url_modal()
				}
				if ui.button("Esc", "whitespace-nowrap rounded bg-surface-hi px-2 py-1 font-mono text-[11px] text-ink-muted ring-1 ring-border hover:text-ink") {
					set_library_open(false)
				}
			}
		}

		if s.search_active || len(s.search_buf) > 0 {
			if ui.div("border-b border-border px-3 py-2") {
				res := ui.text_input(&s.search_buf, "h-8 w-full bg-canvas px-2.5 text-xs", "Filter title, channel, folder... (Esc)")
				if s.want_modal_focus && s.modal == .None && s.search_active {
					ui.focus(res.id)
					s.want_modal_focus = false
				}
				if res.changed {
					s.selected_vid_idx = 0
				}
				if res.submitted {
					s.search_active = false
					ui.focus(0)
					if idx := current_selected_video_index(); idx >= 0 {
						set_active_video(idx, auto_download = true)
					}
				}
			}
		}

		folders := library_folders(&s.lib, context.temp_allocator)
		if ui.div("flex flex-wrap items-center gap-1 border-b border-border px-3 py-2") {
			all_cls := ui.cx(
				"rounded px-2 py-0.5 font-mono text-[11px] transition-colors",
				s.folder_filter == "" ? "bg-surface-hi text-accent ring-1 ring-accent/50" : "text-ink-muted hover:text-ink hover:bg-surface",
			)
			if ui.button("All", all_cls) {
				delete(s.folder_filter)
				s.folder_filter = ""
				s.selected_vid_idx = 0
			}
			for f in folders {
				ui.push_id(f)
				act := s.folder_filter == f
				cls := ui.cx(
					"rounded px-2 py-0.5 font-mono text-[11px] transition-colors",
					act ? "bg-surface-hi text-accent ring-1 ring-accent/50" : "text-ink-muted hover:text-ink hover:bg-surface",
				)
				if ui.button(f, cls) {
					delete(s.folder_filter)
					s.folder_filter = strings.clone(f)
					s.selected_vid_idx = 0
				}
				ui.pop_id()
			}
		}

		indices := filtered_video_indices(context.temp_allocator)
		if ui.div("min-h-0 flex-1 overflow-y-auto p-2 flex flex-col gap-1") {
			if len(indices) == 0 {
				if ui.div("flex flex-col items-start gap-2 rounded-md border border-border bg-canvas p-3") {
					ui.text("No videos match", "text-xs font-medium text-ink")
					ui.text("Press [a] to add a YouTube URL or [f] to clear folder filters.", "text-xs text-ink-muted")
				}
			} else {
				dl_st, dl_id, dl_pct, _ := yt_snapshot(&s.yt, context.temp_allocator)
				for lib_idx, list_pos in indices {
					v := s.lib.videos[lib_idx]
					ui.key(v.id)
					is_selected := list_pos == s.selected_vid_idx
					is_playing := v.id == s.playing_vid_id
					_, local_exists := video_file_path(s.cache_dir, v, context.temp_allocator)
					is_dl := (dl_st == .Downloading || dl_st == .Fetching_Meta) && dl_id == v.id

					row_cls := ui.cx(
						"flex w-full flex-col gap-1 rounded-md px-2.5 py-2 text-left transition-colors",
						is_selected ? "bg-surface ring-1 ring-accent/70" : (is_playing ? "bg-surface ring-1 ring-border" : "hover:bg-surface/70"),
					)
					if ui.div(ui.cx("cursor-pointer", row_cls), {.Focusable}) {
						if ui.div("flex w-full items-center gap-2") {
							if is_dl {
								ui.el("size-2 shrink-0 rounded-full bg-warn animate-pulse")
							} else if local_exists {
								ui.el("size-2 shrink-0 rounded-full bg-ok")
							} else {
								ui.el("size-2 shrink-0 rounded-full border border-ink-dim")
							}
							ui.text(v.title, "min-w-0 flex-1 truncate text-[13px] font-medium text-ink")
						}
						if ui.div("flex w-full items-center justify-between gap-2 pl-4") {
							meta := fmt.tprintf("%s · %d bm", v.folder, len(v.bookmarks))
							ui.text(meta, "truncate font-mono text-[11px] text-ink-muted")
							if is_dl {
								ui.text(fmt.tprintf("%.0f%%", dl_pct), "shrink-0 font-mono text-[11px] tabular-nums text-warn")
							} else if v.duration_sec > 0 {
								ui.text(format_time(v.duration_sec), "shrink-0 font-mono text-[11px] tabular-nums text-ink-muted")
							}
						}
						if ui.clicked() {
							s.selected_vid_idx = list_pos
							set_active_video(lib_idx, auto_download = false)
							set_library_open(false)
							s.pane = .Player
						}
					}
				}
			}
		}

		if ui.div("border-t border-border px-3 py-1.5 font-mono text-[10px] text-ink-muted") {
			ui.text("j/k · Enter play · d dl · / find · f · x", "truncate")
		}
	}
}

render_status_bar :: proc() {
	if ui.div("flex h-6 shrink-0 items-center justify-between gap-2 border-t border-border bg-shell px-3 font-mono text-[10px]") {
		if !s.library_open && s.toast_msg != "" && s.now_sec < s.toast_until_sec {
			col := s.toast_is_err ? "text-breath" : "text-accent"
			ui.text(s.toast_msg, ui.cx("min-w-0 flex-1 truncate font-medium", col))
		} else {
			hint := ""
			if s.library_open {
				hint = "LIBRARY · j/k · Enter play/dl · f folder · / find · a add"
			} else if s.pane == .Player {
				hint = "PLAYER · Spc · h/l 5s · H/L 1s · [/] 10% · -/= 5% · _/+ 1% · s save"
			} else {
				hint = "BOOKMARKS · j/k · J/K move · Enter loop · e edit · s spd · x del · T cycle"
			}
			ui.text(hint, "min-w-0 flex-1 truncate text-ink-muted")
		}

		ui.text("libmpv · yt-dlp · F1", "shrink-0 whitespace-nowrap text-ink-dim")
	}
}
