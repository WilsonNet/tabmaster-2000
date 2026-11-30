package tabmaster

import "core:encoding/json"
import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"
import "core:sync"
import "core:thread"
import sdl "vendor:sdl3"

Download_Status :: enum {
	Idle,
	Fetching_Meta,
	Downloading,
	Done,
	Error,
}

Yt_Result_Kind :: enum {
	None,
	Meta_Added,
	Download_Finished,
	Failed,
}

Yt_Worker :: struct {
	mutex:        sync.Mutex,
	status:       Download_Status,
	active_id:    string,
	active_url:   string,
	active_folder: string,
	dest_dir:     string,
	progress_pct: f32,
	status_line:  string,
	// Completed event queue (consumed on main thread)
	pending_kind: Yt_Result_Kind,
	res_id:       string,
	res_url:      string,
	res_folder:   string,
	res_title:    string,
	res_channel:  string,
	res_duration: f64,
	res_file:     string,
	res_error:    string,
	res_auto_play: bool,
	wake_event:   u32,
}

Yt_Job_Args :: struct {
	worker:    ^Yt_Worker,
	id:        string,
	url:       string,
	folder:    string,
	dest_dir:  string,
	auto_play: bool,
}

@(private)
yt_wake_ui :: proc(w: ^Yt_Worker) {
	if w.wake_event != 0 {
		ev: sdl.Event
		ev.type = cast(sdl.EventType)w.wake_event
		_ = sdl.PushEvent(&ev)
	}
}

yt_is_busy :: proc(w: ^Yt_Worker) -> bool {
	sync.mutex_lock(&w.mutex)
	defer sync.mutex_unlock(&w.mutex)
	return w.status == .Fetching_Meta || w.status == .Downloading
}

yt_snapshot :: proc(w: ^Yt_Worker, allocator := context.temp_allocator) -> (status: Download_Status, id: string, pct: f32, line: string) {
	sync.mutex_lock(&w.mutex)
	defer sync.mutex_unlock(&w.mutex)
	return w.status, strings.clone(w.active_id, allocator), w.progress_pct, strings.clone(w.status_line, allocator)
}

yt_start_add_url :: proc(w: ^Yt_Worker, url: string, folder: string) -> bool {
	sync.mutex_lock(&w.mutex)
	if w.status == .Fetching_Meta || w.status == .Downloading {
		sync.mutex_unlock(&w.mutex)
		return false
	}
	id, _ := extract_youtube_id(url)
	clean_folder := sanitize_folder(folder)
	delete(w.active_id)
	delete(w.active_url)
	delete(w.active_folder)
	delete(w.status_line)
	w.status = .Fetching_Meta
	w.active_id = id
	w.active_url = strings.clone(strings.trim_space(url))
	w.active_folder = clean_folder
	w.progress_pct = 0
	w.status_line = strings.clone("Fetching video metadata...")
	sync.mutex_unlock(&w.mutex)

	args := new(Yt_Job_Args)
	args.worker = w
	args.id = strings.clone(id)
	args.url = strings.clone(strings.trim_space(url))
	args.folder = strings.clone(clean_folder)
	t := thread.create_and_start_with_poly_data(args, yt_meta_worker, self_cleanup = true)
	return t != nil
}

yt_start_download :: proc(w: ^Yt_Worker, v: Video_Item, cache_dir: string, auto_play: bool) -> bool {
	sync.mutex_lock(&w.mutex)
	if w.status == .Fetching_Meta || w.status == .Downloading {
		sync.mutex_unlock(&w.mutex)
		return false
	}
	dest_dir := video_folder_dir(cache_dir, v.folder, context.allocator)
	_ = os.make_directory_all(dest_dir)
	delete(w.active_id)
	delete(w.active_url)
	delete(w.active_folder)
	delete(w.dest_dir)
	delete(w.status_line)
	w.status = .Downloading
	w.active_id = strings.clone(v.id)
	w.active_url = strings.clone(v.url)
	w.active_folder = strings.clone(v.folder)
	w.dest_dir = dest_dir
	w.progress_pct = 0
	w.status_line = strings.clone("Starting yt-dlp...")
	sync.mutex_unlock(&w.mutex)

	args := new(Yt_Job_Args)
	args.worker = w
	args.id = strings.clone(v.id)
	args.url = strings.clone(v.url)
	args.folder = strings.clone(v.folder)
	args.dest_dir = strings.clone(dest_dir)
	args.auto_play = auto_play
	t := thread.create_and_start_with_poly_data(args, yt_download_worker, self_cleanup = true)
	return t != nil
}

@(private)
yt_meta_worker :: proc(args: ^Yt_Job_Args) {
	defer {
		delete(args.id)
		delete(args.url)
		delete(args.folder)
		free(args)
	}
	w := args.worker
	cmd := [?]string{
		"yt-dlp",
		"--dump-single-json",
		"--no-warnings",
		"--no-playlist",
		args.url,
	}
	state, out, err_out, exec_err := os.process_exec({command = cmd[:]}, context.allocator)
	defer delete(out)
	defer delete(err_out)

	if exec_err != nil || !state.exited || state.exit_code != 0 {
		msg := strings.trim_space(string(err_out))
		if msg == "" {
			msg = "yt-dlp metadata lookup failed"
		}
		if len(msg) > 160 {
			msg = msg[:160]
		}
		sync.mutex_lock(&w.mutex)
		w.status = .Error
		w.pending_kind = .Failed
		delete(w.res_id)
		delete(w.res_error)
		w.res_id = strings.clone(args.id)
		w.res_error = strings.clone(msg)
		sync.mutex_unlock(&w.mutex)
		yt_wake_ui(w)
		return
	}

	Meta_Json :: struct {
		id:       string `json:"id"`,
		title:    string `json:"title"`,
		uploader: string `json:"uploader"`,
		channel:  string `json:"channel"`,
		duration: f64    `json:"duration"`,
	}
	m: Meta_Json
	_ = json.unmarshal(out, &m)
	defer {
		delete(m.id)
		delete(m.title)
		delete(m.uploader)
		delete(m.channel)
	}

	vid_id := m.id != "" ? m.id : args.id
	title := m.title != "" ? m.title : args.url
	channel := m.uploader != "" ? m.uploader : (m.channel != "" ? m.channel : "YouTube")

	sync.mutex_lock(&w.mutex)
	w.status = .Done
	w.pending_kind = .Meta_Added
	delete(w.res_id)
	delete(w.res_url)
	delete(w.res_folder)
	delete(w.res_title)
	delete(w.res_channel)
	w.res_id = strings.clone(vid_id)
	w.res_url = strings.clone(args.url)
	w.res_folder = strings.clone(args.folder)
	w.res_title = strings.clone(title)
	w.res_channel = strings.clone(channel)
	w.res_duration = m.duration
	sync.mutex_unlock(&w.mutex)
	yt_wake_ui(w)
}

@(private)
parse_ytdlp_progress :: proc(line: string) -> (pct: f32, ok: bool) {
	// Matches "[download]  42.3% of ..."
	if !strings.contains(line, "[download]") {
		return 0, false
	}
	pidx := strings.index_byte(line, '%')
	if pidx < 0 {
		return 0, false
	}
	start := pidx - 1
	for start >= 0 && ((line[start] >= '0' && line[start] <= '9') || line[start] == '.') {
		start -= 1
	}
	num_str := line[start + 1:pidx]
	if num_str == "" {
		return 0, false
	}
	v, parsed := strconv.parse_f32(num_str)
	if !parsed {
		return 0, false
	}
	return clamp(v, 0, 100), true
}

@(private)
yt_download_worker :: proc(args: ^Yt_Job_Args) {
	defer {
		delete(args.id)
		delete(args.url)
		delete(args.folder)
		delete(args.dest_dir)
		free(args)
	}
	w := args.worker
	out_tmpl, _ := filepath.join({args.dest_dir, fmt.tprintf("%s.%%(ext)s", args.id)}, context.allocator)
	defer delete(out_tmpl)

	cmd := [?]string{
		"yt-dlp",
		"--newline",
		"--no-playlist",
		"-f",
		"bv*[height<=1080][ext=mp4]+ba[ext=m4a]/b[height<=1080][ext=mp4]/bv*[height<=1080]+ba/b",
		"--merge-output-format",
		"mp4",
		"-o",
		out_tmpl,
		args.url,
	}

	r, wp, perr := os.pipe()
	if perr != nil {
		sync.mutex_lock(&w.mutex)
		w.status = .Error
		w.pending_kind = .Failed
		delete(w.res_error)
		w.res_error = strings.clone("Failed to open pipe for yt-dlp")
		sync.mutex_unlock(&w.mutex)
		yt_wake_ui(w)
		return
	}

	proc_, start_err := os.process_start({
		command = cmd[:],
		stdout  = wp,
		stderr  = wp,
	})
	os.close(wp)
	if start_err != nil {
		os.close(r)
		sync.mutex_lock(&w.mutex)
		w.status = .Error
		w.pending_kind = .Failed
		delete(w.res_error)
		w.res_error = strings.clone("Could not launch yt-dlp (is it installed on PATH?)")
		sync.mutex_unlock(&w.mutex)
		yt_wake_ui(w)
		return
	}

	buf: [4096]u8
	acc := make([dynamic]u8, context.allocator)
	defer delete(acc)
	last_line: string
	defer delete(last_line)

	for {
		n, rerr := os.read(r, buf[:])
		if n > 0 {
			append(&acc, ..buf[:n])
			for {
				nl := -1
				for b, i in acc {
					if b == '\n' || b == '\r' {
						nl = i
						break
					}
				}
				if nl < 0 {
					break
				}
				line := strings.trim_space(string(acc[:nl]))
				if line != "" {
					delete(last_line)
					last_line = strings.clone(line)
					if pct, ok := parse_ytdlp_progress(line); ok {
						sync.mutex_lock(&w.mutex)
						w.progress_pct = pct
						delete(w.status_line)
						w.status_line = strings.clone(fmt.tprintf("Downloading %.0f%%", pct))
						sync.mutex_unlock(&w.mutex)
						yt_wake_ui(w)
					} else if strings.contains(line, "[Merger]") || strings.contains(line, "Merging") {
						sync.mutex_lock(&w.mutex)
						w.progress_pct = 99
						delete(w.status_line)
						w.status_line = strings.clone("Merging audio & video...")
						sync.mutex_unlock(&w.mutex)
						yt_wake_ui(w)
					}
				}
				remove_range(&acc, 0, nl + 1)
			}
		}
		if rerr != nil || n <= 0 {
			break
		}
	}
	os.close(r)
	st, _ := os.process_wait(proc_)

	if !st.exited || st.exit_code != 0 {
		msg := last_line != "" ? last_line : "yt-dlp download failed"
		if len(msg) > 160 {
			msg = msg[:160]
		}
		sync.mutex_lock(&w.mutex)
		w.status = .Error
		w.pending_kind = .Failed
		delete(w.res_id)
		delete(w.res_error)
		w.res_id = strings.clone(args.id)
		w.res_error = strings.clone(msg)
		sync.mutex_unlock(&w.mutex)
		yt_wake_ui(w)
		return
	}

	// Find resulting media file
	found_path := ""
	for ext in ([?]string{".mp4", ".mkv", ".webm", ".m4v"}) {
		cand, _ := filepath.join({args.dest_dir, fmt.tprintf("%s%s", args.id, ext)}, context.temp_allocator)
		if os.exists(cand) {
			found_path = strings.clone(cand)
			break
		}
	}

	sync.mutex_lock(&w.mutex)
	if found_path == "" {
		w.status = .Error
		w.pending_kind = .Failed
		delete(w.res_id)
		delete(w.res_error)
		w.res_id = strings.clone(args.id)
		w.res_error = strings.clone("Download finished but media file not found")
	} else {
		w.status = .Done
		w.progress_pct = 100
		w.pending_kind = .Download_Finished
		delete(w.res_id)
		delete(w.res_file)
		w.res_id = strings.clone(args.id)
		w.res_file = found_path
		w.res_auto_play = args.auto_play
		delete(w.status_line)
		w.status_line = strings.clone("Ready")
	}
	sync.mutex_unlock(&w.mutex)
	yt_wake_ui(w)
}
