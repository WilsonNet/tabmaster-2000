package tabmaster

import "core:c"

foreign import libmpv "system:mpv"
foreign import libc "system:c"

// LC_NUMERIC is 4 on macOS and 1 on Linux glibc
when ODIN_OS == .Darwin {
	LC_NUMERIC :: 4
} else {
	LC_NUMERIC :: 1
}

@(default_calling_convention = "c")
foreign libc {
	setlocale :: proc(category: c.int, locale: cstring) -> cstring ---
}

Mpv_Handle :: distinct rawptr
Mpv_Render_Context :: distinct rawptr

Mpv_Format :: enum c.int {
	NONE       = 0,
	STRING     = 1,
	OSD_STRING = 2,
	FLAG       = 3,
	INT64      = 4,
	DOUBLE     = 5,
	NODE       = 6,
	NODE_ARRAY = 7,
	NODE_MAP   = 8,
	BYTE_ARRAY = 9,
}

Mpv_Event_Id :: enum c.int {
	NONE               = 0,
	SHUTDOWN           = 1,
	LOG_MESSAGE        = 2,
	GET_PROPERTY_REPLY = 3,
	SET_PROPERTY_REPLY = 4,
	COMMAND_REPLY      = 5,
	START_FILE         = 6,
	END_FILE           = 7,
	FILE_LOADED        = 8,
	IDLE               = 11,
	TICK               = 14,
	CLIENT_MESSAGE     = 16,
	VIDEO_RECONFIG     = 17,
	AUDIO_RECONFIG     = 18,
	SEEK               = 20,
	PLAYBACK_RESTART   = 21,
	PROPERTY_CHANGE    = 22,
	QUEUE_OVERFLOW     = 24,
	HOOK               = 25,
}

Mpv_Event_Property :: struct {
	name:   cstring,
	format: Mpv_Format,
	data:   rawptr,
}

Mpv_Event :: struct {
	event_id:       Mpv_Event_Id,
	error:          c.int,
	reply_userdata: u64,
	data:           rawptr,
}

Mpv_Render_Param_Type :: enum c.int {
	INVALID                = 0,
	API_TYPE               = 1,
	OPENGL_INIT_PARAMS     = 2,
	OPENGL_FBO             = 3,
	FLIP_Y                 = 4,
	DEPTH                  = 5,
	ICC_PROFILE            = 6,
	AMBIENT_LIGHT          = 7,
	X11_DISPLAY            = 8,
	WL_DISPLAY             = 9,
	ADVANCED_CONTROL       = 10,
	NEXT_FRAME_INFO        = 11,
	BLOCK_FOR_TARGET_TIME  = 12,
	SKIP_RENDERING         = 13,
	DRM_DISPLAY            = 14,
	DRM_DRAW_SURFACE_SIZE  = 15,
	DRM_DISPLAY_V2         = 16,
	SW_SIZE                = 17,
	SW_FORMAT              = 18,
	SW_STRIDE              = 19,
	SW_POINTER             = 20,
}

Mpv_Render_Param :: struct {
	type: Mpv_Render_Param_Type,
	data: rawptr,
}

MPV_RENDER_API_TYPE_SW :: cstring("sw")
MPV_RENDER_UPDATE_FRAME :: u64(1) << 0

Mpv_Render_Update_Fn :: proc "c" (cb_ctx: rawptr)

@(default_calling_convention = "c")
foreign libmpv {
	mpv_error_string :: proc(error: c.int) -> cstring ---
	mpv_free :: proc(data: rawptr) ---
	mpv_create :: proc() -> Mpv_Handle ---
	mpv_initialize :: proc(ctx: Mpv_Handle) -> c.int ---
	mpv_terminate_destroy :: proc(ctx: Mpv_Handle) ---
	mpv_set_option_string :: proc(ctx: Mpv_Handle, name: cstring, data: cstring) -> c.int ---
	mpv_command :: proc(ctx: Mpv_Handle, args: [^]cstring) -> c.int ---
	mpv_command_async :: proc(ctx: Mpv_Handle, reply_userdata: u64, args: [^]cstring) -> c.int ---
	mpv_command_string :: proc(ctx: Mpv_Handle, args: cstring) -> c.int ---
	mpv_set_property :: proc(ctx: Mpv_Handle, name: cstring, format: Mpv_Format, data: rawptr) -> c.int ---
	mpv_set_property_string :: proc(ctx: Mpv_Handle, name: cstring, data: cstring) -> c.int ---
	mpv_get_property :: proc(ctx: Mpv_Handle, name: cstring, format: Mpv_Format, data: rawptr) -> c.int ---
	mpv_observe_property :: proc(ctx: Mpv_Handle, reply_userdata: u64, name: cstring, format: Mpv_Format) -> c.int ---
	mpv_wait_event :: proc(ctx: Mpv_Handle, timeout: c.double) -> ^Mpv_Event ---

	mpv_render_context_create :: proc(res: ^Mpv_Render_Context, mpv: Mpv_Handle, params: [^]Mpv_Render_Param) -> c.int ---
	mpv_render_context_set_update_callback :: proc(ctx: Mpv_Render_Context, callback: Mpv_Render_Update_Fn, callback_ctx: rawptr) ---
	mpv_render_context_update :: proc(ctx: Mpv_Render_Context) -> u64 ---
	mpv_render_context_render :: proc(ctx: Mpv_Render_Context, params: [^]Mpv_Render_Param) -> c.int ---
	mpv_render_context_report_swap :: proc(ctx: Mpv_Render_Context) ---
	mpv_render_context_free :: proc(ctx: Mpv_Render_Context) ---
}
