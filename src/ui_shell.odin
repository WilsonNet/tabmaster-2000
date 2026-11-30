package tabmaster

import "core:fmt"
import "core:math"
import "core:strings"
import ui "vinland:vui"
import "vinland:vui/app"

Ruler_Draw_Data :: struct {
	duration_sec:      f64,
	pos_sec:           f64,
	has_a:             bool,
	has_b:             bool,
	a_sec:             f64,
	b_sec:             f64,
	loop_enabled:      bool,
	breathing:         bool,
	breath_frac:       f32,
	active_bm_idx:     int,
	bookmarks:         []Bookmark,
	col_track:         ui.Color,
	col_track_fill:    ui.Color,
	col_bm:            ui.Color,
	col_bm_active:     ui.Color,
	col_loop_fill:     ui.Color,
	col_accent:        ui.Color,
	col_ink:           ui.Color,
	col_muted:         ui.Color,
	col_breath:        ui.Color,
	col_border:        ui.Color,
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
	bm_y := r.y + 6
	bm_h: f32 = 12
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
	bar_y := r.y + 26
	bar_h: f32 = 10
	ui.draw_rect(ctx, {track_x, bar_y, track_w, bar_h}, d.col_track, 5)

	// Progress fill
	pos_frac := f32(clamp(d.pos_sec / dur, 0.0, 1.0))
	if pos_frac > 0 {
		ui.draw_rect(ctx, {track_x, bar_y, pos_frac * track_w, bar_h}, d.col_track_fill, 5)
	}

	// A-B Loop Range Highlight + Bracket Caps
	if d.has_a {
		ax := track_x + f32(clamp(d.a_sec / dur, 0.0, 1.0)) * track_w
		if d.has_b && d.b_sec > d.a_sec {
			bx := track_x + f32(clamp(d.b_sec / dur, 0.0, 1.0)) * track_w
			lw := max(f32(3), bx - ax)
			ui.draw_rect(ctx, {ax, bar_y - 2, lw, bar_h + 4}, d.col_loop_fill, 3)
			cap_col := d.loop_enabled ? d.col_accent : d.col_muted
			ui.draw_rect(ctx, {ax - 1, bar_y - 5, 3, bar_h + 10}, cap_col, 1)
			ui.draw_rect(ctx, {bx - 2, bar_y - 5, 3, bar_h + 10}, cap_col, 1)
		} else {
			ui.draw_rect(ctx, {ax - 1, bar_y - 5, 3, bar_h + 10}, d.col_accent, 1)
		}
	}

	// Playhead needle
	px := track_x + pos_frac * track_w
	ui.draw_rect(ctx, {px - 1.5, bm_y - 2, 3, (bar_y + bar_h + 4) - (bm_y - 2)}, d.col_ink, 1.5)
	ui.draw_circle(ctx, {px, bar_y + bar_h * 0.5}, 6, d.col_ink)
	ui.draw_circle(ctx, {px, bar_y + bar_h * 0.5}, 3, d.col_accent)

	// Lane 3 (bottom): Breath Countdown Strip (rest indicator between reps)
	br_y := r.y + 44
	br_h: f32 = 4
	ui.draw_rect(ctx, {track_x, br_y, track_w, br_h}, d.col_border, 2)
	if d.breathing {
		bf := clamp(d.breath_frac, 0.0, 1.0)
		ui.draw_rect(ctx, {track_x, br_y, bf * track_w, br_h}, d.col_breath, 2)
	}
}

build_ui :: proc(a: ^app.App) {
	if ui.div("flex h-full flex-col bg-canvas text-ink select-none") {
		render_top_bar(a)

		if ui.div("flex min-h-0 flex-1") {
			render_library_rail(a)
			render_player_column(a)
			render_bookmarks_inspector(a)
		}

		render_status_bar()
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
	if ui.div("flex h-11 shrink-0 items-center justify-between gap-3 border-b border-border bg-shell px-4") {
		// Left: Wordmark + Active video identity
		if ui.div("flex min-w-0 flex-1 items-center gap-3") {
			if ui.div("flex shrink-0 items-center gap-2") {
				ui.icon(s.logo_icon, "size-5 text-accent")
				ui.text("TABMASTER 2000", "text-xs font-semibold tracking-wider text-ink")
			}

			ui.el("h-4 w-px bg-border")

			if v := active_video_ptr(); v != nil {
				if ui.div("flex min-w-0 items-center gap-2") {
					ui.text(v.folder, "shrink-0 rounded bg-surface-hi px-2 py-0.5 font-mono text-[11px] text-accent")
					ui.text(v.title, "min-w-0 truncate text-[13px] font-medium text-ink")
				}
			} else {
				ui.text("No video loaded", "text-[13px] text-ink-muted")
			}
		}

		// Right: Download status + Pane switcher + Help button
		if ui.div("flex shrink-0 items-center gap-2") {
			dl_st, _, dl_pct, dl_line := yt_snapshot(&s.yt, context.temp_allocator)
			if dl_st == .Fetching_Meta || dl_st == .Downloading {
				if ui.div("flex items-center gap-2 rounded bg-accent-soft px-2.5 py-1 ring-1 ring-accent/40") {
					ui.el("size-2 rounded-full bg-accent animate-pulse")
					msg := dl_st == .Fetching_Meta ? "yt-dlp metadata..." : fmt.tprintf("yt-dlp %.0f%%", dl_pct)
					_ = dl_line
					ui.text(msg, "font-mono text-[11px] font-medium tabular-nums text-accent")
				}
			}

			// Context pane indicator pills [1] [2] [3]
			if ui.div("flex items-center gap-1 rounded-md bg-canvas p-0.5 ring-1 ring-border") {
				panes := [?]struct {
					p:     Pane,
					label: string,
				}{
					{.Library, "1 Library"},
					{.Player, "2 Player"},
					{.Bookmarks, "3 Bookmarks"},
				}
				for item in panes {
					active := s.pane == item.p
					cls := ui.cx(
						"rounded px-2 py-1 font-mono text-[11px] transition-colors",
						active ? "bg-accent text-shell font-semibold" : "text-ink-muted hover:text-ink hover:bg-surface",
					)
					if ui.button(item.label, cls) {
						s.pane = item.p
					}
				}
			}

			if ui.button("F1 Help", "rounded-md bg-surface-hi px-2.5 py-1 font-mono text-[11px] font-medium text-ink ring-1 ring-border hover:bg-surface hover:ring-accent/50") {
				s.modal = s.modal == .Help ? .None : .Help
			}
		}
	}
	_ = a
}

render_library_rail :: proc(a: ^app.App) {
	focused := s.pane == .Library
	rail_cls := ui.cx(
		"flex w-[216px] xl:w-[276px] shrink-0 flex-col border-r bg-shell",
		focused ? "border-accent/50" : "border-border",
	)
	if ui.div(rail_cls) {
		// Pane Header
		if ui.div("flex items-center justify-between border-b border-border px-3 py-2.5") {
			if ui.div("flex items-center gap-2") {
				if focused {
					ui.el("size-1.5 rounded-full bg-accent")
				}
				ui.text("Library", "text-[13px] font-semibold text-ink")
				ui.text(fmt.tprintf("%d", len(s.lib.videos)), "rounded bg-surface px-1.5 py-0.5 font-mono text-[11px] tabular-nums text-ink-muted")
			}
			if ui.button("+ Add [a]", "rounded bg-accent px-2 py-1 font-mono text-[11px] font-semibold text-shell hover:bg-accent-hi") {
				open_add_url_modal()
			}
		}

		// Search input (toggled with `/` or visible when searching)
		if s.search_active || len(s.search_buf) > 0 {
			if ui.div("border-b border-border px-3 py-2") {
				res := ui.text_input(&s.search_buf, "h-8 w-full rounded bg-canvas px-2.5 font-sans text-xs text-ink ring-1 ring-border focus:ring-accent placeholder:text-ink-dim", "Filter title, channel, folder... (Esc)")
				if s.want_modal_focus && s.modal == .None && s.search_active {
					if ln := ui.last(); ln != nil {
						ui.focus(ln.id)
					}
					s.want_modal_focus = false
				}
				if res.changed {
					s.selected_vid_idx = 0
				}
				if res.submitted {
					s.search_active = false
					ui.focus(0)
				}
			}
		}

		// Folder filter bar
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

		// Scrollable Video List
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
					_, local_exists := video_file_path(s.data_dir, v, context.temp_allocator)
					is_dl := (dl_st == .Downloading || dl_st == .Fetching_Meta) && dl_id == v.id

					row_cls := ui.cx(
						"flex w-full flex-col gap-1 rounded-md px-2.5 py-2 text-left transition-colors",
						is_selected && focused ? "bg-surface ring-1 ring-accent/70" : (is_playing ? "bg-surface ring-1 ring-border" : "hover:bg-surface/70"),
					)
					if ui.button_box(row_cls) {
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
							s.pane = .Library
							s.selected_vid_idx = list_pos
							set_active_video(lib_idx, auto_download = false)
						}
					}
				}
			}
		}

		// Footer hint
		if ui.div("border-t border-border px-2.5 py-1.5 font-mono text-[10px] xl:text-[11px] text-ink-muted") {
			ui.text("j/k · Enter play · d dl · /", "whitespace-nowrap")
		}
	}
	_ = a
}

render_player_column :: proc(a: ^app.App) {
	if ui.div("flex min-w-0 flex-1 flex-col bg-canvas") {
		render_video_stage()
		if s.player.loop.phase == .Breathing {
			render_breath_banner()
		}
		render_loop_ruler_bar()
		render_transport_deck()
	}
	_ = a
}

render_breath_banner :: proc() {
	if ui.div("flex shrink-0 items-center justify-between gap-4 border-t border-breath bg-shell px-4 py-2") {
		if ui.div("flex min-w-0 items-center gap-3") {
			ui.el("size-2 shrink-0 rounded-full bg-breath animate-pulse")
			if ui.div("flex min-w-0 flex-col") {
				ui.text("BREATHE · HANDS READY", "whitespace-nowrap font-mono text-[11px] font-semibold tracking-wider text-breath")
				bms := active_bookmarks()
				if s.player.loop.active_bookmark_idx >= 0 && s.player.loop.active_bookmark_idx < len(bms) {
					bm := bms[s.player.loop.active_bookmark_idx]
					ui.text(fmt.tprintf("Next: %s · %.2fx", bm.label, s.player.speed), "truncate text-xs text-ink")
				} else {
					ui.text(fmt.tprintf("Next rep at %s · %.2fx", format_time(s.player.loop.a_sec), s.player.speed), "truncate text-xs text-ink")
				}
			}
		}
		if ui.div("flex shrink-0 items-center gap-3") {
			ui.text(fmt.tprintf("%.1fs", max(0.0, s.player.loop.breath_remaining)), "font-mono text-xl font-bold tabular-nums text-breath")
			if ui.button("Start Now [Space]", "whitespace-nowrap rounded bg-surface-hi px-3 py-1.5 font-mono text-[11px] text-ink ring-1 ring-border hover:ring-accent/60") {
				if loop_skip_breath(&s.player.loop) {
					player_set_paused(&s.player, false)
				}
			}
		}
	}
}

render_video_stage :: proc() {
	v := active_video_ptr()
	focused := s.pane == .Player
	stage_cls := ui.cx(
		"relative flex min-h-0 flex-1 items-center justify-center bg-stage p-3",
		focused ? "ring-1 ring-inset ring-accent/25" : "",
	)

	if ui.div(stage_cls) {
		if s.player.has_video_frame && s.player.video_img != 0 {
			ui.image(s.player.video_img, "h-full w-full object-contain")
		} else if v != nil {
			fpath, local_exists := video_file_path(s.data_dir, v^, context.temp_allocator)
			dl_st, dl_id, dl_pct, dl_line := yt_snapshot(&s.yt, context.temp_allocator)
			is_dl := (dl_st == .Downloading || dl_st == .Fetching_Meta) && dl_id == v.id

			if ui.div("flex max-w-md flex-col items-start gap-3 rounded-lg border border-border bg-surface p-6") {
				if ui.div("flex items-center gap-2.5") {
					ui.icon(s.logo_icon, "size-6 shrink-0 text-accent")
					ui.text(v.title, "text-base font-semibold leading-snug text-ink")
				}
				ui.text(fmt.tprintf("%s · %s", v.channel != "" ? v.channel : "YouTube", format_time(v.duration_sec)), "font-mono text-xs text-ink-muted")

				if is_dl {
					if ui.div("flex w-full flex-col gap-2 pt-1") {
						ui.text(dl_line != "" ? dl_line : "Downloading...", "font-mono text-xs text-accent")
						if ui.div("h-2 w-full overflow-hidden rounded-full bg-canvas") {
							ui.el("h-full rounded-full bg-accent")
							ui.last_style().width = ui.pct(clamp(dl_pct, 2, 100))
						}
					}
				} else if local_exists {
					ui.text(fmt.tprintf("Local file ready: %s", fpath), "font-mono text-xs text-ok")
					if ui.button("Load in Player [Enter]", "mt-1 rounded-md bg-accent px-4 py-2 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
						player_load_file(&s.player, fpath, v.last_pos_sec, v.last_speed)
					}
				} else {
					ui.text("Video binary is not cached locally yet. Keep library.json in git and download media on demand.", "text-xs leading-relaxed text-ink-muted")
					ui.text(fmt.tprintf("Target: data/videos/%s/%s.mp4", v.folder, v.id), "font-mono text-[11px] text-ink-dim")
					if ui.div("flex items-center gap-2 pt-1") {
						if ui.button("Download & Play [Enter]", "rounded-md bg-accent px-4 py-2 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
							download_selected_video(auto_play = true)
						}
						if ui.button("Download Only [d]", "rounded-md bg-surface-hi px-3 py-2 font-mono text-xs text-ink ring-1 ring-border hover:ring-accent/50") {
							download_selected_video(auto_play = false)
						}
					}
				}
			}
		} else {
			if ui.div("flex max-w-sm flex-col items-start gap-2 rounded-lg border border-border bg-surface p-6") {
				ui.text("Empty Practice Library", "text-base font-semibold text-ink")
				ui.text("Add a YouTube guitar tab or lesson video to start looping sections.", "text-xs leading-relaxed text-ink-muted")
				if ui.button("+ Add YouTube URL [a]", "mt-2 rounded-md bg-accent px-4 py-2 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
					open_add_url_modal()
				}
			}
		}
	}
}

render_loop_ruler_bar :: proc() {
	v := active_video_ptr()
	dur := s.player.duration_sec > 1.0 ? s.player.duration_sec : (v != nil && v.duration_sec > 1.0 ? v.duration_sec : 212.0)

	if ui.div("flex h-[84px] shrink-0 flex-col justify-between border-t border-border bg-surface px-4 py-2") {
		// Top readout line
		if ui.div("flex items-center justify-between gap-2") {
			if ui.div("flex items-center gap-3") {
				ui.text(
					fmt.tprintf("%s / %s", format_time(s.player.pos_sec, true), format_time(dur, false)),
					"font-mono text-xs font-medium tabular-nums text-ink",
				)
				if s.player.loop.has_a {
					ab_str := s.player.loop.has_b ? fmt.tprintf("A %s  ·  B %s", format_time(s.player.loop.a_sec, true), format_time(s.player.loop.b_sec, true)) : fmt.tprintf("A %s  ·  B --:--", format_time(s.player.loop.a_sec, true))
					ui.text(ab_str, "rounded bg-accent-soft px-2 py-0.5 font-mono text-[11px] tabular-nums text-accent")
				} else {
					ui.text("[i] Set A  ·  [o] Set B", "font-mono text-[11px] text-ink-muted")
				}
			}
			if ui.div("flex items-center gap-3") {
				if s.player.loop.enabled {
					ui.text(fmt.tprintf("Rep #%d", s.player.loop.rep_count + 1), "font-mono text-[11px] tabular-nums text-accent")
				}
				if s.player.loop.phase == .Breathing {
					ui.text(fmt.tprintf("Rest %.1fs", max(0.0, s.player.loop.breath_remaining)), "font-mono text-[11px] font-semibold tabular-nums text-breath")
				}
			}
		}

		// Custom SDF Practice Loop Ruler Canvas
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

		ui.canvas("h-[52px] w-full cursor-pointer", draw_practice_ruler, rd)
		// Scrub on click/drag across ruler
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

render_transport_deck :: proc() {
	if ui.div("flex h-[52px] shrink-0 items-center justify-between gap-1.5 border-t border-border bg-shell px-2.5 xl:px-3") {
		// Left: Play/Pause, Seek, Loop controls
		if ui.div("flex items-center gap-1") {
			play_lbl := s.player.paused ? "Play [Spc]" : "Pause"
			if ui.button(play_lbl, "whitespace-nowrap rounded-md bg-accent px-2 xl:px-2.5 py-1.5 font-mono text-[11px] xl:text-xs font-semibold text-shell hover:bg-accent-hi") {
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
			if ui.button("-5s", "whitespace-nowrap rounded bg-surface px-1.5 xl:px-2 py-1.5 font-mono text-[11px] xl:text-xs text-ink-muted ring-1 ring-border hover:text-ink") {
				player_seek_rel(&s.player, -5.0)
			}
			if ui.button("+5s", "whitespace-nowrap rounded bg-surface px-1.5 xl:px-2 py-1.5 font-mono text-[11px] xl:text-xs text-ink-muted ring-1 ring-border hover:text-ink") {
				player_seek_rel(&s.player, 5.0)
			}

			loop_cls := ui.cx(
				"ml-0.5 whitespace-nowrap rounded px-1.5 xl:px-2 py-1.5 font-mono text-[11px] xl:text-xs font-medium ring-1 transition-colors",
				s.player.loop.enabled ? "bg-accent-soft text-accent ring-accent" : "bg-surface text-ink-muted ring-border hover:text-ink",
			)
			if ui.button(s.player.loop.enabled ? "Loop ON [l]" : "Loop [l]", loop_cls) {
				_ = loop_toggle(&s.player.loop)
			}

			mode_lbl := s.player.loop.mode == .Cycle_All ? "Cycle [L]" : "Single [L]"
			mode_cls := ui.cx(
				"whitespace-nowrap rounded px-1.5 xl:px-2 py-1.5 font-mono text-[11px] xl:text-xs ring-1 transition-colors",
				s.player.loop.mode == .Cycle_All ? "bg-surface-hi text-accent ring-accent/50" : "bg-surface text-ink-muted ring-border hover:text-ink",
			)
			if ui.button(mode_lbl, mode_cls) {
				s.player.loop.mode = s.player.loop.mode == .Single ? .Cycle_All : .Single
			}
		}

		// Center: Speed controls
		if ui.div("flex shrink-0 items-center gap-0.5 xl:gap-1 rounded-md bg-surface px-1 xl:px-1.5 py-1 ring-1 ring-border") {
			if ui.button("[", "whitespace-nowrap rounded px-1 xl:px-1.5 py-0.5 font-mono text-[11px] xl:text-xs text-ink-muted hover:bg-surface-hi hover:text-ink") {
				player_set_speed(&s.player, s.player.speed - 0.10)
			}
			ui.text(fmt.tprintf("%.2fx", s.player.speed), "whitespace-nowrap px-0.5 xl:px-1 font-mono text-[11px] xl:text-xs font-semibold tabular-nums text-ink")
			if ui.button("]", "whitespace-nowrap rounded px-1 xl:px-1.5 py-0.5 font-mono text-[11px] xl:text-xs text-ink-muted hover:bg-surface-hi hover:text-ink") {
				player_set_speed(&s.player, s.player.speed + 0.10)
			}
			if ui.button("1x", "whitespace-nowrap rounded bg-canvas px-1 xl:px-1.5 py-0.5 font-mono text-[10px] xl:text-[11px] text-ink-muted hover:text-ink") {
				player_set_speed(&s.player, 1.0)
			}
		}

		// Right: Breath Rest Interval + Volume
		if ui.div("flex shrink-0 items-center gap-1") {
			if ui.div("flex items-center gap-0.5 xl:gap-1 rounded-md bg-surface px-1 xl:px-1.5 py-1 ring-1 ring-border") {
				ui.text("Rest", "whitespace-nowrap pl-0.5 font-mono text-[10px] xl:text-[11px] text-ink-muted")
				if ui.button("r-", "whitespace-nowrap rounded px-1 xl:px-1.5 py-0.5 font-mono text-[11px] xl:text-xs text-ink-muted hover:bg-surface-hi hover:text-ink") {
					adjust_rest_interval(-1.0)
				}
				ui.text(fmt.tprintf("%.0fs", s.player.loop.rest_interval_sec), "whitespace-nowrap px-0.5 font-mono text-[11px] xl:text-xs font-semibold tabular-nums text-breath")
				if ui.button("R+", "whitespace-nowrap rounded px-1 xl:px-1.5 py-0.5 font-mono text-[11px] xl:text-xs text-ink-muted hover:bg-surface-hi hover:text-ink") {
					adjust_rest_interval(1.0)
				}
			}

			vol_lbl := s.player.muted ? "Mute" : fmt.tprintf("%.0f%%", s.player.volume)
			if ui.button(vol_lbl, "whitespace-nowrap rounded bg-surface px-1.5 xl:px-2 py-1.5 font-mono text-[10px] xl:text-[11px] tabular-nums text-ink-muted ring-1 ring-border hover:text-ink") {
				player_toggle_mute(&s.player)
			}
		}
	}
}

render_bookmarks_inspector :: proc(a: ^app.App) {
	focused := s.pane == .Bookmarks
	bms := active_bookmarks()
	panel_cls := ui.cx(
		"flex w-[244px] xl:w-[288px] shrink-0 flex-col border-l bg-canvas",
		focused ? "border-accent/50" : "border-border",
	)
	if ui.div(panel_cls) {
		// Header
		if ui.div("flex items-center justify-between border-b border-border bg-shell px-3 py-2.5") {
			if ui.div("flex items-center gap-2") {
				if focused {
					ui.el("size-1.5 rounded-full bg-accent")
				}
				ui.text("Bookmarks", "text-[13px] font-semibold text-ink")
				ui.text(fmt.tprintf("%d", len(bms)), "rounded bg-surface px-1.5 py-0.5 font-mono text-[11px] tabular-nums text-ink-muted")
			}
			if ui.button("+ Save [b]", "rounded bg-surface-hi px-2 py-1 font-mono text-[11px] font-medium text-accent ring-1 ring-accent/40 hover:bg-accent hover:text-shell") {
				open_save_bookmark_modal(-1)
			}
		}

		// Quick A/B marker action bar
		if ui.div("flex items-center gap-1.5 border-b border-border px-3 py-2") {
			if ui.button(s.player.loop.has_a ? fmt.tprintf("A %s", format_time(s.player.loop.a_sec, true)) : "Set A [i]", "flex-1 rounded bg-surface py-1 font-mono text-[11px] tabular-nums text-ink ring-1 ring-border hover:ring-accent/50") {
				loop_set_a(&s.player.loop, s.player.pos_sec)
			}
			if ui.button(s.player.loop.has_b ? fmt.tprintf("B %s", format_time(s.player.loop.b_sec, true)) : "Set B [o]", "flex-1 rounded bg-surface py-1 font-mono text-[11px] tabular-nums text-ink ring-1 ring-border hover:ring-accent/50") {
				loop_set_b(&s.player.loop, s.player.pos_sec)
			}
			if ui.button("Clr [c]", "rounded bg-surface px-2 py-1 font-mono text-[11px] text-ink-muted ring-1 ring-border hover:text-ink") {
				loop_clear(&s.player.loop)
			}
		}

		// Scrollable Bookmarks List
		if ui.div("min-h-0 flex-1 overflow-y-auto p-2 flex flex-col gap-1.5") {
			if len(bms) == 0 {
				if ui.div("flex flex-col items-start gap-2 rounded-md border border-border bg-surface p-3") {
					ui.text("No sections bookmarked", "text-xs font-medium text-ink")
					ui.text("Mark start with [i], end with [o], then press [b] to save a practice loop.", "text-xs leading-relaxed text-ink-muted")
				}
			} else {
				for bm, i in bms {
					ui.key(bm.id)
					is_sel := i == s.selected_bm_idx
					is_looping := s.player.loop.enabled && s.player.loop.active_bookmark_idx == i
					card_cls := ui.cx(
						"flex w-full flex-col gap-1.5 rounded-md p-2.5 text-left transition-colors",
						is_looping ? "bg-accent-soft ring-1 ring-accent" : (is_sel && focused ? "bg-surface ring-1 ring-accent/70" : "bg-surface/70 ring-1 ring-border hover:bg-surface"),
					)
					if ui.button_box(card_cls) {
						if ui.div("flex w-full items-center justify-between gap-2") {
							ui.text(bm.label, "min-w-0 flex-1 truncate text-[13px] font-medium text-ink")
							if is_looping {
								ui.text("LOOP", "shrink-0 rounded bg-accent px-1.5 py-0.5 font-mono text-[10px] font-semibold text-shell")
							}
						}
						if ui.div("flex w-full items-center justify-between gap-1.5") {
							ui.text(fmt.tprintf("%s–%s", format_time_smart(bm.start_sec), format_time_smart(bm.end_sec)), "shrink-0 whitespace-nowrap font-mono text-[11px] tabular-nums text-ink-muted")
							if ui.div("flex shrink-0 items-center gap-1") {
								spd := bm.speed > 0 ? bm.speed : 1.0
								ui.text(fmt.tprintf("%.2fx", spd), "rounded bg-canvas px-1 py-0.5 font-mono text-[10px] tabular-nums text-accent")
								iv := bm.interval_sec >= 0 ? bm.interval_sec : s.lib.default_loop_interval_sec
								ui.text(fmt.tprintf("%.0fs", iv), "rounded bg-canvas px-1 py-0.5 font-mono text-[10px] tabular-nums text-ink-muted")
							}
						}
						if ui.clicked() {
							s.pane = .Bookmarks
							activate_bookmark(i)
						}
					}
				}
			}
		}

		// Footer hint
		if ui.div("border-t border-border bg-shell px-2.5 py-1.5 font-mono text-[10px] xl:text-[11px] text-ink-muted") {
			ui.text("j/k · Enter loop · e edit · x del", "whitespace-nowrap")
		}
	}
	_ = a
}

render_status_bar :: proc() {
	if ui.div("flex h-7 shrink-0 items-center justify-between border-t border-border bg-shell px-3 font-mono text-[11px]") {
		// Left: Toast or context hint
		if s.toast_msg != "" && s.now_sec < s.toast_until_sec {
			col := s.toast_is_err ? "text-breath" : "text-accent"
			ui.text(s.toast_msg, ui.cx("truncate font-medium", col))
		} else {
			hint := ""
			switch s.pane {
			case .Library:
				hint = "LIBRARY · j/k select · Enter play/dl · f folder · / search · a add URL"
			case .Player:
				hint = "PLAYER · Space play · Left/Right 5s · [/] speed · i/o A-B · b save · r/R rest"
			case .Bookmarks:
				hint = "BOOKMARKS · j/k select · Enter loop · e edit · s save speed · L cycle all"
			}
			ui.text(hint, "truncate text-ink-muted")
		}

		// Right: Engine status
		ui.text("libmpv · yt-dlp · F1 Help", "shrink-0 text-ink-dim")
	}
}
