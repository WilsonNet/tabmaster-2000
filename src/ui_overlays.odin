package tabmaster

import "core:fmt"
import ui "vinland:vui"

render_help_overlay :: proc() {
	ctx_scope := pane_scope(s.pane)
	ctx_name := pane_label(s.pane)
	ctx_docs := shortcuts_for_scope(ctx_scope, context.temp_allocator)
	play_docs := shortcuts_for_scope(.Playback, context.temp_allocator)
	glob_docs := shortcuts_for_scope(.Global, context.temp_allocator)

	if ui.div("fixed inset-0 z-50 flex items-center justify-center bg-black/75 p-3 sm:p-6") {
		if ui.div("flex max-h-full w-full max-w-[820px] flex-col overflow-hidden rounded-lg border border-border bg-canvas shadow-2xl") {
			// Header
			if ui.div("flex items-center justify-between gap-2 border-b border-border bg-shell px-4 py-3") {
				if ui.div("flex min-w-0 items-center gap-2") {
					ui.text("Shortcuts", "text-sm font-semibold text-ink")
					ui.text(fmt.tprintf("CONTEXT: %s", ctx_name), "truncate rounded bg-accent px-2 py-0.5 font-mono text-[10px] font-semibold text-shell")
				}
				if ui.button("Close [Esc]", "shrink-0 whitespace-nowrap rounded bg-surface-hi px-2 py-1 font-mono text-[11px] text-ink-muted ring-1 ring-border hover:text-ink") {
					s.modal = .None
				}
			}

			// Body
			if ui.div("min-h-0 flex-1 overflow-y-auto p-5 flex flex-col gap-4") {
				// Primary Context-Aware Section
				if ui.div("flex flex-col gap-2 rounded-md border border-accent/50 bg-surface p-4") {
					ui.text(fmt.tprintf("Active Pane: %s", ctx_name), "text-xs font-semibold uppercase tracking-wider text-accent")
					if ui.div("grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-2 pt-1") {
						for doc in ctx_docs {
							render_shortcut_row(doc)
						}
					}
				}

				// 2-Column Playback & Global
				if ui.div("grid grid-cols-1 md:grid-cols-2 gap-4") {
					if ui.div("flex flex-col gap-2 rounded-md border border-border bg-surface p-4") {
						ui.text("Playback & Speed (Curated mpv)", "text-xs font-semibold uppercase tracking-wider text-ink")
						if ui.div("flex flex-col gap-2 pt-1") {
							for doc in play_docs {
								render_shortcut_row(doc)
							}
						}
					}

					if ui.div("flex flex-col gap-2 rounded-md border border-border bg-surface p-4") {
						ui.text("Global Vim Navigation", "text-xs font-semibold uppercase tracking-wider text-ink")
						if ui.div("flex flex-col gap-2 pt-1") {
							for doc in glob_docs {
								render_shortcut_row(doc)
							}
						}
					}
				}

				ui.text(
					"Unused mpv shortcuts (subtitles, audio tracks, shaders, screenshots, pan/zoom) are removed so Vim and loop keys stay conflict-free.",
					"text-xs text-ink-muted",
				)
			}
		}
	}
}

render_shortcut_row :: proc(doc: Shortcut_Doc) {
	if ui.div("flex items-center justify-between gap-3") {
		ui.text(doc.desc, "min-w-0 flex-1 text-xs text-ink")
		ui.text(doc.keys, "shrink-0 rounded bg-canvas px-2 py-0.5 font-mono text-[11px] font-medium text-accent ring-1 ring-border")
	}
}

render_add_url_overlay :: proc() {
	if ui.div("fixed inset-0 z-50 flex items-center justify-center bg-black/75 p-3 sm:p-6") {
		if ui.div("flex w-full max-w-[520px] flex-col overflow-hidden rounded-lg border border-border bg-canvas shadow-2xl") {
			if ui.div("flex items-center justify-between border-b border-border bg-shell px-4 py-3") {
				ui.text("Add YouTube Video", "text-sm font-semibold text-ink")
				if ui.button("Cancel [Esc]", "whitespace-nowrap rounded bg-surface-hi px-2 py-1 font-mono text-[11px] text-ink-muted ring-1 ring-border hover:text-ink") {
					s.modal = .None
				}
			}

			if ui.div("flex flex-col gap-3.5 p-4") {
				if ui.div("flex flex-col gap-1.5") {
					ui.text("YouTube URL", "font-mono text-xs font-medium text-ink-muted")
					res := ui.text_input(&s.url_buf, "h-9 w-full rounded-md bg-surface px-3 font-mono text-xs text-ink ring-1 ring-border focus:ring-accent placeholder:text-ink-dim", "https://www.youtube.com/watch?v=...")
					if s.want_modal_focus {
						if ln := ui.last(); ln != nil {
							ui.focus(ln.id)
						}
						s.want_modal_focus = false
					}
					if res.submitted {
						commit_add_url_modal()
					}
				}

				if ui.div("flex flex-col gap-1.5") {
					ui.text("Folder (git-tracked organization)", "font-mono text-xs font-medium text-ink-muted")
					res_f := ui.text_input(&s.folder_buf, "h-9 w-full rounded-md bg-surface px-3 font-mono text-xs text-ink ring-1 ring-border focus:ring-accent placeholder:text-ink-dim", "inbox")
					if res_f.submitted {
						commit_add_url_modal()
					}
				}

				if s.modal_err != "" {
					ui.text(s.modal_err, "font-mono text-xs text-breath")
				}

				if ui.div("flex items-center justify-end gap-2 pt-1") {
					if ui.button("Cancel", "rounded-md bg-surface px-3.5 py-2 font-mono text-xs text-ink-muted ring-1 ring-border hover:text-ink") {
						s.modal = .None
					}
					if ui.button("Add to Library [Enter]", "rounded-md bg-accent px-4 py-2 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
						commit_add_url_modal()
					}
				}
			}
		}
	}
}

render_bookmark_overlay :: proc() {
	is_edit := s.bm_editing_idx >= 0
	if ui.div("fixed inset-0 z-50 flex items-center justify-center bg-black/75 p-3 sm:p-6") {
		if ui.div("flex w-full max-w-[460px] flex-col overflow-hidden rounded-lg border border-border bg-canvas shadow-2xl") {
			if ui.div("flex items-center justify-between border-b border-border bg-shell px-4 py-3") {
				ui.text(is_edit ? "Edit Bookmark" : "Save Practice Bookmark", "text-sm font-semibold text-ink")
				if ui.button("Cancel [Esc]", "whitespace-nowrap rounded bg-surface-hi px-2 py-1 font-mono text-[11px] text-ink-muted ring-1 ring-border hover:text-ink") {
					s.modal = .None
				}
			}

			if ui.div("flex flex-col gap-3.5 p-4") {
				ui.text(
					fmt.tprintf("Range: %s  ->  %s", format_time(s.bm_pending_a, true), format_time(s.bm_pending_b, true)),
					"rounded bg-accent-soft px-3 py-2 font-mono text-xs tabular-nums text-accent ring-1 ring-accent/40",
				)

				if ui.div("flex flex-col gap-1.5") {
					ui.text("Section Label", "font-mono text-xs font-medium text-ink-muted")
					res := ui.text_input(&s.bm_label_buf, "h-9 w-full rounded-md bg-surface px-3 font-sans text-sm text-ink ring-1 ring-border focus:ring-accent placeholder:text-ink-dim", "Chorus Riff")
					if s.want_modal_focus {
						if ln := ui.last(); ln != nil {
							ui.focus(ln.id)
						}
						s.want_modal_focus = false
					}
					if res.submitted {
						commit_bookmark_modal()
					}
				}

				if ui.div("grid grid-cols-2 gap-3") {
					if ui.div("flex flex-col gap-1.5") {
						ui.text("Speed (0.25 - 2.00)", "font-mono text-xs font-medium text-ink-muted")
						res_s := ui.text_input(&s.bm_speed_buf, "h-9 w-full rounded-md bg-surface px-3 font-mono text-xs tabular-nums text-ink ring-1 ring-border focus:ring-accent", "0.75")
						if res_s.submitted {
							commit_bookmark_modal()
						}
					}
					if ui.div("flex flex-col gap-1.5") {
						ui.text("Breath Rest (sec)", "font-mono text-xs font-medium text-ink-muted")
						res_i := ui.text_input(&s.bm_interval_buf, "h-9 w-full rounded-md bg-surface px-3 font-mono text-xs tabular-nums text-ink ring-1 ring-border focus:ring-accent", "5.0")
						if res_i.submitted {
							commit_bookmark_modal()
						}
					}
				}

				if ui.div("flex items-center justify-end gap-2 pt-1") {
					if ui.button("Cancel", "rounded-md bg-surface px-3.5 py-2 font-mono text-xs text-ink-muted ring-1 ring-border hover:text-ink") {
						s.modal = .None
					}
					if ui.button(is_edit ? "Save Changes [Enter]" : "Save & Loop [Enter]", "rounded-md bg-accent px-4 py-2 font-mono text-xs font-semibold text-shell hover:bg-accent-hi") {
						commit_bookmark_modal()
					}
				}
			}
		}
	}
}
