package tabmaster

import "core:encoding/json"
import "core:fmt"
import "core:math"
import "core:os"
import "core:path/filepath"
import "core:slice"
import "core:strings"

Bookmark :: struct {
	id:           string `json:"id"`,
	label:        string `json:"label"`,
	start_sec:    f64    `json:"start_sec"`,
	end_sec:      f64    `json:"end_sec"`,
	speed:        f64    `json:"speed"`,
	interval_sec: f64    `json:"interval_sec"`, // < 0 means use library default_loop_interval_sec
}

Video_Item :: struct {
	id:           string            `json:"id"`,
	url:          string            `json:"url"`,
	title:        string            `json:"title"`,
	channel:      string            `json:"channel"`,
	duration_sec: f64               `json:"duration_sec"`,
	folder:       string            `json:"folder"`,
	last_speed:   f64               `json:"last_speed"`,
	last_pos_sec: f64               `json:"last_pos_sec"`,
	bookmarks:    [dynamic]Bookmark `json:"bookmarks"`,
}

Library :: struct {
	version:                   int                 `json:"version"`,
	default_loop_interval_sec: f64                 `json:"default_loop_interval_sec"`,
	videos:                    [dynamic]Video_Item `json:"videos"`,
}

library_default :: proc() -> Library {
	return Library{
		version = 1,
		default_loop_interval_sec = 5.0,
	}
}

bookmark_destroy :: proc(bm: ^Bookmark) {
	delete(bm.id)
	delete(bm.label)
}

video_destroy :: proc(v: ^Video_Item) {
	delete(v.id)
	delete(v.url)
	delete(v.title)
	delete(v.channel)
	delete(v.folder)
	for &bm in v.bookmarks {
		bookmark_destroy(&bm)
	}
	delete(v.bookmarks)
}

library_destroy :: proc(lib: ^Library) {
	for &v in lib.videos {
		video_destroy(&v)
	}
	delete(lib.videos)
	lib^ = {}
}

extract_youtube_id :: proc(raw_url: string) -> (id: string, ok: bool) {
	u := strings.trim_space(raw_url)
	if u == "" {
		return "", false
	}

	// Strip fragment if present
	if hash := strings.index_byte(u, '#'); hash >= 0 {
		u = u[:hash]
	}

	// 1. youtu.be/<id>
	if idx := strings.index(u, "youtu.be/"); idx >= 0 {
		rest := u[idx + len("youtu.be/"):]
		end := len(rest)
		for i in 0 ..< len(rest) {
			if rest[i] == '?' || rest[i] == '&' || rest[i] == '/' {
				end = i
				break
			}
		}
		cand := rest[:end]
		if len(cand) >= 6 {
			return strings.clone(cand), true
		}
	}

	// 2. watch?v=<id> or &v=<id>
	for pat in ([]string{"?v=", "&v="}) {
		if idx := strings.index(u, pat); idx >= 0 {
			rest := u[idx + len(pat):]
			end := len(rest)
			for i in 0 ..< len(rest) {
				if rest[i] == '&' || rest[i] == '/' {
					end = i
					break
				}
			}
			cand := rest[:end]
			if len(cand) >= 6 {
				return strings.clone(cand), true
			}
		}
	}

	// 3. /shorts/<id>, /embed/<id>, /live/<id>
	for seg in ([]string{"/shorts/", "/embed/", "/live/"}) {
		if idx := strings.index(u, seg); idx >= 0 {
			rest := u[idx + len(seg):]
			end := len(rest)
			for i in 0 ..< len(rest) {
				if rest[i] == '?' || rest[i] == '&' || rest[i] == '/' {
					end = i
					break
				}
			}
			cand := rest[:end]
			if len(cand) >= 6 {
				return strings.clone(cand), true
			}
		}
	}

	// Fallback deterministic slug for non-YouTube URLs
	h: u32 = 2166136261
	for i in 0 ..< len(u) {
		h ~= u32(u[i])
		h *= 16777619
	}
	return fmt.aprintf("vid-%08x", h), false
}

sanitize_folder :: proc(raw: string, allocator := context.allocator) -> string {
	s := strings.trim_space(strings.to_lower(raw, context.temp_allocator))
	if s == "" {
		return strings.clone("inbox", allocator)
	}
	sb := strings.builder_make(context.temp_allocator)
	prev_dash := false
	for i in 0 ..< len(s) {
		c := s[i]
		is_alnum := (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
		if is_alnum || c == '_' {
			strings.write_byte(&sb, c)
			prev_dash = false
		} else if c == '-' || c == ' ' || c == '/' || c == '\\' {
			if strings.builder_len(sb) > 0 && !prev_dash {
				strings.write_byte(&sb, '-')
				prev_dash = true
			}
		}
	}
	out := strings.trim(strings.to_string(sb), "-")
	if out == "" || out == "." || out == ".." {
		return strings.clone("inbox", allocator)
	}
	return strings.clone(out, allocator)
}

resolve_xdg_config_dir :: proc(xdg_config_home, home: string, allocator := context.allocator) -> string {
	if xdg_config_home != "" {
		p, _ := filepath.join({xdg_config_home, "tabmaster-2000"}, allocator)
		return p
	}
	if home != "" {
		p, _ := filepath.join({home, ".config", "tabmaster-2000"}, allocator)
		return p
	}
	p, _ := filepath.join({".config", "tabmaster-2000"}, allocator)
	return p
}

resolve_xdg_cache_dir :: proc(xdg_cache_home, home: string, allocator := context.allocator) -> string {
	if xdg_cache_home != "" {
		p, _ := filepath.join({xdg_cache_home, "tabmaster-2000"}, allocator)
		return p
	}
	if home != "" {
		p, _ := filepath.join({home, ".cache", "tabmaster-2000"}, allocator)
		return p
	}
	p, _ := filepath.join({".cache", "tabmaster-2000"}, allocator)
	return p
}

default_config_dir :: proc(allocator := context.allocator) -> string {
	if override := os.get_env("TABMASTER_CONFIG_DIR", context.temp_allocator); override != "" {
		return strings.clone(override, allocator)
	}
	xdg := os.get_env("XDG_CONFIG_HOME", context.temp_allocator)
	home := os.get_env("HOME", context.temp_allocator)
	return resolve_xdg_config_dir(xdg, home, allocator)
}

default_cache_dir :: proc(allocator := context.allocator) -> string {
	if override := os.get_env("TABMASTER_CACHE_DIR", context.temp_allocator); override != "" {
		return strings.clone(override, allocator)
	}
	xdg := os.get_env("XDG_CACHE_HOME", context.temp_allocator)
	home := os.get_env("HOME", context.temp_allocator)
	return resolve_xdg_cache_dir(xdg, home, allocator)
}

video_folder_dir :: proc(cache_dir: string, folder: string, allocator := context.temp_allocator) -> string {
	f := sanitize_folder(folder, context.temp_allocator)
	p, _ := filepath.join({cache_dir, "videos", f}, allocator)
	return p
}

video_file_path :: proc(cache_dir: string, v: Video_Item, allocator := context.temp_allocator) -> (path: string, exists: bool) {
	dir := video_folder_dir(cache_dir, v.folder, context.temp_allocator)
	exts := [?]string{".mp4", ".mkv", ".webm", ".m4v"}
	for ext in exts {
		cand, _ := filepath.join({dir, strings.concatenate({v.id, ext}, context.temp_allocator)}, context.temp_allocator)
		if os.exists(cand) {
			return strings.clone(cand, allocator), true
		}
	}
	p, _ := filepath.join({dir, strings.concatenate({v.id, ".mp4"}, context.temp_allocator)}, allocator)
	return p, false
}

library_load :: proc(path: string) -> (lib: Library, ok: bool) {
	lib = library_default()
	if !os.exists(path) {
		return lib, false
	}
	data, err := os.read_entire_file(path, context.allocator)
	if err != nil {
		return lib, false
	}
	defer delete(data)

	parsed: Library
	if uerr := json.unmarshal(data, &parsed); uerr != nil {
		return lib, false
	}
	if parsed.version == 0 {
		parsed.version = 1
	}
	if parsed.default_loop_interval_sec <= 0 {
		parsed.default_loop_interval_sec = 5.0
	}
	for &v in parsed.videos {
		if v.folder == "" {
			v.folder = strings.clone("inbox")
		} else {
			clean := sanitize_folder(v.folder)
			delete(v.folder)
			v.folder = clean
		}
		if v.last_speed <= 0 {
			v.last_speed = 1.0
		}
		if v.id == "" && v.url != "" {
			v.id, _ = extract_youtube_id(v.url)
		}
	}
	return parsed, true
}

library_save :: proc(path: string, lib: ^Library) -> bool {
	dir := filepath.dir(path)
	if dir != "" && dir != "." {
		_ = os.make_directory_all(dir)
	}
	opt := json.Marshal_Options{
		pretty     = true,
		use_spaces = true,
		spaces     = 2,
	}
	bytes, err := json.marshal(lib^, opt, context.temp_allocator)
	if err != nil {
		return false
	}
	with_nl := strings.concatenate({string(bytes), "\n"}, context.temp_allocator)
	werr := os.write_entire_file(path, transmute([]u8)with_nl)
	return werr == nil
}

library_folders :: proc(lib: ^Library, allocator := context.temp_allocator) -> []string {
	seen := make(map[string]struct{}, context.temp_allocator)
	list := make([dynamic]string, allocator)
	for v in lib.videos {
		f := v.folder != "" ? v.folder : "inbox"
		if f not_in seen {
			seen[f] = {}
			append(&list, strings.clone(f, allocator))
		}
	}
	slice.sort(list[:])
	return list[:]
}

library_find_video_idx :: proc(lib: ^Library, id: string) -> int {
	for v, i in lib.videos {
		if v.id == id {
			return i
		}
	}
	return -1
}

bookmarks_reorder :: proc(
	bms: []Bookmark,
	from_idx: int,
	delta: int,
	active_idx: ^int = nil,
) -> (new_idx: int, moved: bool) {
	n := len(bms)
	if n < 2 || from_idx < 0 || from_idx >= n || delta == 0 {
		return clamp(from_idx, 0, max(0, n - 1)), false
	}
	to_idx := from_idx + delta
	if to_idx < 0 || to_idx >= n {
		return from_idx, false
	}
	if to_idx > from_idx {
		for i := from_idx; i < to_idx; i += 1 {
			bms[i], bms[i + 1] = bms[i + 1], bms[i]
		}
	} else {
		for i := from_idx; i > to_idx; i -= 1 {
			bms[i], bms[i - 1] = bms[i - 1], bms[i]
		}
	}
	if active_idx != nil && active_idx^ >= 0 && active_idx^ < n {
		a := active_idx^
		if a == from_idx {
			active_idx^ = to_idx
		} else if from_idx < to_idx && a > from_idx && a <= to_idx {
			active_idx^ = a - 1
		} else if to_idx < from_idx && a >= to_idx && a < from_idx {
			active_idx^ = a + 1
		}
	}
	return to_idx, true
}

format_time :: proc(sec: f64, show_tenths := false, allocator := context.temp_allocator) -> string {
	s := sec
	if math.is_nan(s) || math.is_inf(s, 0) || s < 0 {
		s = 0
	}
	total_tenths := int(math.round(s * 10.0))
	tenths := total_tenths % 10
	whole := total_tenths / 10
	hrs := whole / 3600
	mins := (whole % 3600) / 60
	secs := whole % 60
	if hrs > 0 {
		if show_tenths {
			return fmt.aprintf("%d:%02d:%02d.%d", hrs, mins, secs, tenths, allocator = allocator)
		}
		return fmt.aprintf("%d:%02d:%02d", hrs, mins, secs, allocator = allocator)
	}
	if show_tenths {
		return fmt.aprintf("%02d:%02d.%d", mins, secs, tenths, allocator = allocator)
	}
	return fmt.aprintf("%02d:%02d", mins, secs, allocator = allocator)
}

format_time_smart :: proc(sec: f64, allocator := context.temp_allocator) -> string {
	s := sec
	if math.is_nan(s) || math.is_inf(s, 0) || s < 0 {
		s = 0
	}
	total_tenths := int(math.round(s * 10.0))
	return format_time(s, (total_tenths % 10) != 0, allocator)
}
