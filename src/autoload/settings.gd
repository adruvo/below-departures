extends Node
## Loads, applies and saves player settings. Values live in SettingsData; this node only
## pushes them into the engine. Applied once at boot, then on every change.

const DEFAULT_PATH: String = "user://settings.cfg"
## Actions the player may rebind. ui_* actions stay fixed so menus always work.
const REMAPPABLE_ACTIONS: Array[StringName] = [
	&"camera_left",
	&"camera_right",
	&"camera_up",
	&"camera_down",
	&"turn_left",
	&"turn_right",
	&"zoom_in",
	&"zoom_out",
	&"remove",
	&"remove_here",
	&"build_menu",
	&"rotate_part",
	&"mirror_part",
	&"undo",
	&"redo",
	&"copy_area",
	&"time_pause",
	&"slower",
	&"faster",
	&"show_board",
	&"show_trouble",
	&"show_blueprints",
	&"show_heat",
	&"open_label",
	&"show_works",
	&"show_shelf",
	&"show_late",
	&"show_floor",
	&"pause",
]

var data: SettingsData = SettingsData.new()

var _path: String = DEFAULT_PATH
var _default_bindings: Dictionary[StringName, Array] = {}


func _ready() -> void:
	for action: StringName in REMAPPABLE_ACTIONS:
		if InputMap.has_action(action):
			_default_bindings[action] = InputMap.action_get_events(action)
	data.load_from(_path)
	apply_all()
	get_tree().root.size_changed.connect(_apply_ui_scale)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Switches the settings file (tests use a throwaway path) and reloads from it.
func use_path(file_path: String) -> void:
	_path = file_path
	data.reset()
	data.load_from(_path)
	apply_all()


func save() -> Error:
	return data.save_to(_path)


func reset_to_defaults() -> void:
	data.reset()
	apply_all()
	save()


func apply_all() -> void:
	_apply_audio()
	_apply_window()
	_apply_ui_scale()
	_apply_language()
	_apply_bindings()
	_apply_motion()
	Palette.color_safe = data.color_safe_palette
	Events.setting_changed.emit(&"")


func set_master_volume(value: float) -> void:
	data.master_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"master_volume")


func set_music_volume(value: float) -> void:
	data.music_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"music_volume")


func set_machine_volume(value: float) -> void:
	data.machine_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"machine_volume")


func set_signal_volume(value: float) -> void:
	data.signal_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"signal_volume")


func set_interface_volume(value: float) -> void:
	data.interface_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"interface_volume")


func set_announcement_volume(value: float) -> void:
	data.announcement_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"announcement_volume")


func set_mono(enabled: bool) -> void:
	data.mono = enabled
	_apply_audio()
	_changed(&"mono")


func set_quiet_nights(enabled: bool) -> void:
	data.quiet_nights = enabled
	_apply_audio()
	_changed(&"quiet_nights")


## Audio listens to setting_changed.
func set_machine_sound(design: SettingsData.MachineSound) -> void:
	data.machine_sound = design
	_changed(&"machine_sound")


func set_captions(enabled: bool) -> void:
	data.captions = enabled
	_changed(&"captions")


func set_window_mode(mode: SettingsData.WindowMode) -> void:
	data.window_mode = mode
	_apply_window()
	_changed(&"window_mode")


func set_vsync(enabled: bool) -> void:
	data.vsync = enabled
	_apply_window()
	_changed(&"vsync")


## The scenes that own lights and materials listen to setting_changed.
func set_quality(quality: SettingsData.Quality) -> void:
	data.quality = quality
	_changed(&"quality")


func set_ui_scale(value: float) -> void:
	data.ui_scale = clampf(value, SettingsData.UI_SCALE_MIN, SettingsData.UI_SCALE_MAX)
	_apply_ui_scale()
	_changed(&"ui_scale")


func set_language(locale: String) -> void:
	data.language = locale
	_apply_language()
	_changed(&"language")


func set_reduced_motion(enabled: bool) -> void:
	data.reduced_motion = enabled
	_apply_motion()
	_changed(&"reduced_motion")


func set_color_safe_palette(enabled: bool) -> void:
	data.color_safe_palette = enabled
	Palette.color_safe = enabled
	_changed(&"color_safe_palette")


func set_part_keys(enabled: bool) -> void:
	data.part_keys = enabled
	_changed(&"part_keys")


func set_rule_pause(enabled: bool) -> void:
	data.rule_pause = enabled
	_changed(&"rule_pause")


func set_click_to_drag(enabled: bool) -> void:
	data.click_to_drag = enabled
	_changed(&"click_to_drag")


## How the list of departures was left.
func set_board(is_folded: bool, is_wide: bool) -> void:
	data.board_folded = is_folded
	data.board_wide = is_wide
	_changed(&"board")


func _apply_motion() -> void:
	Juice.reduced_motion = data.reduced_motion
	RenderingServer.global_shader_parameter_set(&"calm", 1.0 if data.reduced_motion else 0.0)


## Language in use right now ("en", "sk").
func current_language() -> String:
	return data.resolve_language(OS.get_locale(), GameConfig.SUPPORTED_LOCALES)


## Replaces the binding of one device kind (keyboard or gamepad) for an action and keeps
## the bindings of the other kind.
func rebind(action: StringName, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	var replace_pad: bool = _is_pad(event)
	var events: Array[InputEvent] = []
	for existing: InputEvent in InputMap.action_get_events(action):
		if _is_pad(existing) != replace_pad:
			events.append(existing)
	events.append(event)
	data.set_binding(action, events)
	_apply_bindings()
	_changed(&"input_bindings")


func reset_bindings() -> void:
	data.clear_bindings()
	_apply_bindings()
	_changed(&"input_bindings")


func _changed(key: StringName) -> void:
	Events.setting_changed.emit(key)


func _apply_audio() -> void:
	SoundBuses.set_volume(SoundBuses.MASTER, data.master_volume)
	SoundBuses.set_volume(SoundBuses.MUSIC, data.music_volume)
	SoundBuses.set_volume(SoundBuses.MACHINE, data.machine_volume)
	SoundBuses.set_volume(SoundBuses.SIGNALS, data.signal_volume)
	SoundBuses.set_volume(SoundBuses.INTERFACE, data.interface_volume)
	SoundBuses.set_volume(SoundBuses.ANNOUNCEMENTS, data.announcement_volume)
	SoundBuses.set_switch(SoundBuses.MONO, data.mono)
	SoundBuses.set_switch(SoundBuses.QUIET, data.quiet_nights)


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _window_is_embedded():
		return
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	match data.window_mode:
		SettingsData.WindowMode.BORDERLESS_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_FULLSCREEN
		SettingsData.WindowMode.EXCLUSIVE_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	var current: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_full: bool = (
		current == DisplayServer.WINDOW_MODE_FULLSCREEN
		or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	# Leave maximized / user sized windows alone when the setting says windowed.
	if mode != current and (mode != DisplayServer.WINDOW_MODE_WINDOWED or is_full):
		DisplayServer.window_set_mode(mode)
	var vsync: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED
	)
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)


func _window_is_embedded() -> bool:
	return Engine.is_embedded_in_editor()


func _apply_ui_scale() -> void:
	var window: Window = get_tree().root
	var scale: float = SettingsData.legible_scale(data.ui_scale, window.size)
	if window.content_scale_factor != scale:
		window.content_scale_factor = scale


func _apply_language() -> void:
	TranslationServer.set_locale(current_language())


func _apply_bindings() -> void:
	for action: StringName in _default_bindings:
		var events: Array = _default_bindings[action]
		var key: String = String(action)
		if data.input_bindings.has(key):
			events = data.input_bindings[key]
		InputMap.action_erase_events(action)
		for item: Variant in events:
			if item is InputEvent:
				var event: InputEvent = item
				InputMap.action_add_event(action, event)


static func _is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion
