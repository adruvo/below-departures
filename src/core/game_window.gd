class_name GameWindow
extends RefCounted
## The window of the game: where it is, how big, and how often it gets a new picture.


static func apply(picture: PictureData) -> void:
	Engine.max_fps = picture.frame_limit
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	_move(picture)
	var vsync: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if picture.vsync else DisplayServer.VSYNC_DISABLED
	)
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)


## Every screen with its size, "1: 2560 x 1440".
static func monitors() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for index: int in DisplayServer.get_screen_count():
		var pixels: Vector2i = DisplayServer.screen_get_size(index)
		names.append("%d: %d x %d" % [index + 1, pixels.x, pixels.y])
	return names


## The one the window is on.
static func monitor() -> int:
	return DisplayServer.window_get_current_screen()


static func _move(picture: PictureData) -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	match picture.window_mode:
		PictureData.WindowMode.BORDERLESS_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_FULLSCREEN
		PictureData.WindowMode.EXCLUSIVE_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	# A screen that was unplugged since is no place to go to.
	var there: bool = picture.monitor in range(DisplayServer.get_screen_count())
	if there and picture.monitor != monitor():
		if _is_full():
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_current_screen(picture.monitor)
	# Leave maximized or user sized windows alone when the setting says windowed.
	var is_other: bool = mode != DisplayServer.window_get_mode()
	if is_other and (mode != DisplayServer.WINDOW_MODE_WINDOWED or _is_full()):
		DisplayServer.window_set_mode(mode)


static func _is_full() -> bool:
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	return (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
