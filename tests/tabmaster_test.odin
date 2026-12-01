package tabmaster_tests

import "core:os"
import "core:path/filepath"
import "core:testing"
import tm "../src"

@(test)
test_extract_youtube_id :: proc(t: ^testing.T) {
	id1, ok1 := tm.extract_youtube_id("https://www.youtube.com/watch?v=-lYZ1sqtD-Q")
	defer delete(id1)
	testing.expect(t, ok1, "expected watch URL ok")
	testing.expect_value(t, id1, "-lYZ1sqtD-Q")

	id2, ok2 := tm.extract_youtube_id("https://youtu.be/-lYZ1sqtD-Q?t=42")
	defer delete(id2)
	testing.expect(t, ok2, "expected youtu.be URL ok")
	testing.expect_value(t, id2, "-lYZ1sqtD-Q")

	id3, ok3 := tm.extract_youtube_id("https://www.youtube.com/watch?list=PL123&v=abcDEF12345&index=2")
	defer delete(id3)
	testing.expect(t, ok3, "expected &v= param ok")
	testing.expect_value(t, id3, "abcDEF12345")

	id4, ok4 := tm.extract_youtube_id("https://www.youtube.com/shorts/xyz98765432")
	defer delete(id4)
	testing.expect(t, ok4, "expected shorts URL ok")
	testing.expect_value(t, id4, "xyz98765432")
}

@(test)
test_sanitize_folder :: proc(t: ^testing.T) {
	f1 := tm.sanitize_folder("  Weezer / Blue Album! ")
	defer delete(f1)
	testing.expect_value(t, f1, "weezer-blue-album")

	f2 := tm.sanitize_folder("../../etc")
	defer delete(f2)
	testing.expect_value(t, f2, "etc")

	f3 := tm.sanitize_folder("")
	defer delete(f3)
	testing.expect_value(t, f3, "inbox")
}

@(test)
test_library_roundtrip :: proc(t: ^testing.T) {
	tmp := "/tmp/tabmaster_unit_test"
	_ = os.make_directory_all(tmp)
	path, _ := filepath.join({tmp, "library.json"}, context.temp_allocator)
	defer os.remove_all(tmp)

	lib := tm.library_default()
	lib.default_loop_interval_sec = 5.0
	v := tm.Video_Item{
		id           = "vid1",
		url          = "https://www.youtube.com/watch?v=-lYZ1sqtD-Q",
		title        = "Test Guitar Lesson",
		channel      = "Test Channel",
		duration_sec = 180.0,
		folder       = "rock",
		last_speed   = 0.8,
	}
	append(&v.bookmarks, tm.Bookmark{
		id           = "bm1",
		label        = "Chorus",
		start_sec    = 12.5,
		end_sec      = 28.0,
		speed        = 0.75,
		interval_sec = 5.0,
	})
	append(&lib.videos, v)
	defer {
		delete(lib.videos[0].bookmarks)
		delete(lib.videos)
	}

	testing.expect(t, tm.library_save(path, &lib), "expected library_save to succeed")

	loaded, ok := tm.library_load(path)
	defer tm.library_destroy(&loaded)
	testing.expect(t, ok, "expected library_load to succeed")
	testing.expect_value(t, len(loaded.videos), 1)
	testing.expect_value(t, loaded.videos[0].folder, "rock")
	testing.expect_value(t, len(loaded.videos[0].bookmarks), 1)
	testing.expect_value(t, loaded.videos[0].bookmarks[0].label, "Chorus")
}

@(test)
test_loop_and_breath_state_machine :: proc(t: ^testing.T) {
	ls := tm.loop_default()
	testing.expect_value(t, ls.rest_interval_sec, 5.0)

	tm.loop_set_a(&ls, 10.0)
	tm.loop_set_b(&ls, 20.0)
	testing.expect(t, ls.enabled, "setting B should enable loop")
	testing.expect_value(t, ls.phase, tm.Loop_Phase.Playing_Range)

	// Reaches B -> pause, seek back to A, enter Breathing for 5s
	act1 := tm.loop_tick(&ls, 20.1, false, 0.016, nil, 5.0)
	testing.expect(t, act1.loop_wrapped, "expected loop wrap at B")
	testing.expect(t, act1.should_pause, "expected pause during breath")
	testing.expect(t, act1.should_seek, "expected seek back to A")
	testing.expect_value(t, act1.seek_sec, 10.0)
	testing.expect_value(t, ls.phase, tm.Loop_Phase.Breathing)
	testing.expect_value(t, ls.breath_remaining, 5.0)

	// Step 3s -> still breathing
	act2 := tm.loop_tick(&ls, 10.0, true, 3.0, nil, 5.0)
	testing.expect(t, !act2.should_unpause, "should still be breathing at 2s left")
	testing.expect_value(t, ls.phase, tm.Loop_Phase.Breathing)

	// Step 2.1s -> finish breath, unpause, increment rep
	act3 := tm.loop_tick(&ls, 10.0, true, 2.1, nil, 5.0)
	testing.expect(t, act3.should_unpause, "expected unpause when breath finishes")
	testing.expect_value(t, ls.phase, tm.Loop_Phase.Playing_Range)
	testing.expect_value(t, ls.rep_count, 1)

	// Cycle_All bookmarks mode
	bms := [?]tm.Bookmark{
		{id = "1", label = "A", start_sec = 0, end_sec = 10, speed = 0.7, interval_sec = 0},
		{id = "2", label = "B", start_sec = 15, end_sec = 30, speed = 0.9, interval_sec = 5},
	}
	ls.mode = .Cycle_All
	_ = tm.loop_arm_bookmark(&ls, 0, bms[0], 5.0)
	act4 := tm.loop_tick(&ls, 10.2, false, 0.5, bms[:], 5.0)
	testing.expect_value(t, ls.active_bookmark_idx, 1)
	testing.expect_value(t, act4.seek_sec, 15.0)
	testing.expect(t, act4.should_set_speed, "expected target speed from next bookmark")
	testing.expect_value(t, act4.target_speed, 0.9)
	testing.expect(t, act4.should_pause, "expected breath pause on bookmark 2")

	// Space skip breath
	testing.expect(t, tm.loop_skip_breath(&ls), "expected skip_breath to return unpause")
	testing.expect_value(t, ls.phase, tm.Loop_Phase.Playing_Range)
}

@(test)
test_context_aware_help_shortcuts :: proc(t: ^testing.T) {
	lib_docs := tm.shortcuts_for_scope(.Library, context.temp_allocator)
	play_docs := tm.shortcuts_for_scope(.Player, context.temp_allocator)
	bm_docs := tm.shortcuts_for_scope(.Bookmarks, context.temp_allocator)
	playback_docs := tm.shortcuts_for_scope(.Playback, context.temp_allocator)
	testing.expect(t, len(lib_docs) > 0, "library help docs present")
	testing.expect(t, len(play_docs) > 0, "player help docs present")
	testing.expect(t, len(bm_docs) > 0, "bookmarks help docs present")
	testing.expect_value(t, tm.format_time(125.4, true, context.temp_allocator), "02:05.4")

	has_5 := false
	has_1 := false
	for doc in playback_docs {
		if doc.keys == "- / =" {
			has_5 = true
		}
		if doc.keys == "_ / + · Shift -/=" {
			has_1 = true
		}
	}
	testing.expect(t, has_5, "expected 5% speed shortcut in Playback help docs")
	testing.expect(t, has_1, "expected 1% speed shortcut in Playback help docs")
}

@(test)
test_speed_stepping :: proc(t: ^testing.T) {
	testing.expect_value(t, tm.step_speed(1.00, -0.10), 0.90)
	testing.expect_value(t, tm.step_speed(0.90, 0.10), 1.00)
	testing.expect_value(t, tm.step_speed(1.00, -0.05), 0.95)
	testing.expect_value(t, tm.step_speed(0.95, 0.05), 1.00)
	testing.expect_value(t, tm.step_speed(1.00, -0.01), 0.99)
	testing.expect_value(t, tm.step_speed(0.99, 0.01), 1.00)

	// Repeated 1% decrements should have zero floating-point drift
	spd := 1.00
	for _ in 0 ..< 15 {
		spd = tm.step_speed(spd, -0.01)
	}
	testing.expect_value(t, spd, 0.85)

	// Clamp bounds
	testing.expect_value(t, tm.step_speed(0.25, -0.01), 0.25)
	testing.expect_value(t, tm.step_speed(0.26, -0.05), 0.25)
	testing.expect_value(t, tm.step_speed(2.00, 0.01), 2.00)
	testing.expect_value(t, tm.step_speed(1.98, 0.05), 2.00)
}

@(test)
test_bookmarks_reorder :: proc(t: ^testing.T) {
	bms := [?]tm.Bookmark{
		{id = "a", label = "Intro"},
		{id = "b", label = "Verse"},
		{id = "c", label = "Chorus"},
	}

	// Boundary no-op at top
	idx0, moved0 := tm.bookmarks_reorder(bms[:], 0, -1, nil)
	testing.expect(t, !moved0, "cannot move first bookmark up")
	testing.expect_value(t, idx0, 0)

	// Move active bookmark down (0 -> 1)
	active := 0
	idx1, moved1 := tm.bookmarks_reorder(bms[:], 0, 1, &active)
	testing.expect(t, moved1, "expected move 0 -> 1")
	testing.expect_value(t, idx1, 1)
	testing.expect_value(t, active, 1)
	testing.expect_value(t, bms[0].id, "b")
	testing.expect_value(t, bms[1].id, "a")
	testing.expect_value(t, bms[2].id, "c")

	// Move neighbor across active bookmark (2 -> 1 while active == 1)
	idx2, moved2 := tm.bookmarks_reorder(bms[:], 2, -1, &active)
	testing.expect(t, moved2, "expected move 2 -> 1")
	testing.expect_value(t, idx2, 1)
	testing.expect_value(t, active, 2)
	testing.expect_value(t, bms[1].id, "c")
	testing.expect_value(t, bms[2].id, "a")

	// Boundary no-op at bottom
	idx3, moved3 := tm.bookmarks_reorder(bms[:], 2, 1, &active)
	testing.expect(t, !moved3, "cannot move last bookmark down")
	testing.expect_value(t, idx3, 2)
	testing.expect_value(t, active, 2)

	// Preserve active == -1 when no bookmark is looping
	no_active := -1
	idx4, moved4 := tm.bookmarks_reorder(bms[:], 1, -1, &no_active)
	testing.expect(t, moved4, "expected move 1 -> 0")
	testing.expect_value(t, idx4, 0)
	testing.expect_value(t, no_active, -1)

	// Verify F1 Help docs include reorder shortcut
	bm_docs := tm.shortcuts_for_scope(.Bookmarks, context.temp_allocator)
	has_reorder := false
	for doc in bm_docs {
		if doc.keys == "J / K · Shift+Up/Dn" {
			has_reorder = true
		}
	}
	testing.expect(t, has_reorder, "expected reorder shortcut in Bookmarks help docs")
}

@(test)
test_xdg_path_resolution :: proc(t: ^testing.T) {
	c1 := tm.resolve_xdg_config_dir("/custom/cfg", "/home/alice", context.temp_allocator)
	testing.expect_value(t, c1, "/custom/cfg/tabmaster-2000")

	c2 := tm.resolve_xdg_config_dir("", "/home/alice", context.temp_allocator)
	testing.expect_value(t, c2, "/home/alice/.config/tabmaster-2000")

	k1 := tm.resolve_xdg_cache_dir("/custom/cache", "/home/alice", context.temp_allocator)
	testing.expect_value(t, k1, "/custom/cache/tabmaster-2000")

	k2 := tm.resolve_xdg_cache_dir("", "/home/alice", context.temp_allocator)
	testing.expect_value(t, k2, "/home/alice/.cache/tabmaster-2000")
}
