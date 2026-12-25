extends GdUnitTestSuite

var _path: String


func before_test() -> void:
	_path = create_temp_dir("settings_data").path_join("settings.cfg")
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	return event


func test_defaults() -> void:
	var data: SettingsData = SettingsData.new()
	assert_float(data.master_volume).is_equal(1.0)
	assert_bool(data.picture.vsync).is_true()
	assert_float(data.ui_scale).is_equal(1.0)
	assert_str(data.language).is_equal("")
	assert_bool(data.reduced_motion).is_false()
	assert_bool(data.color_safe_palette).is_false()
	assert_bool(data.click_to_drag).is_false()
	assert_bool(data.part_keys).is_false()
	assert_int(data.picture.quality()).is_equal(PictureData.Quality.HIGH)
	assert_int(data.picture.window_mode).is_equal(PictureData.WindowMode.WINDOWED)


func test_missing_file_keeps_defaults() -> void:
	var data: SettingsData = SettingsData.new()
	assert_int(data.load_from(_path)).is_not_equal(OK)
	assert_float(data.music_volume).is_equal(0.8)


func test_round_trip_of_every_value() -> void:
	var data: SettingsData = SettingsData.new()
	data.master_volume = 0.35
	data.music_volume = 0.1
	data.machine_volume = 0.55
	data.signal_volume = 0.45
	data.interface_volume = 0.65
	data.announcement_volume = 0.25
	data.mono = true
	data.quiet_nights = true
	data.machine_sound = SettingsData.MachineSound.WORKSHOP
	data.captions = true
	data.ui_scale = 1.25
	data.language = "sk"
	data.reduced_motion = true
	data.click_to_drag = true
	data.part_keys = true
	data.rule_pause = true
	data.color_safe_palette = true
	assert_int(data.save_to(_path)).is_equal(OK)
	var loaded: SettingsData = SettingsData.new()
	assert_int(loaded.load_from(_path)).is_equal(OK)
	assert_float(loaded.master_volume).is_equal_approx(0.35, 0.0001)
	assert_float(loaded.music_volume).is_equal_approx(0.1, 0.0001)
	assert_float(loaded.machine_volume).is_equal_approx(0.55, 0.0001)
	assert_float(loaded.signal_volume).is_equal_approx(0.45, 0.0001)
	assert_float(loaded.interface_volume).is_equal_approx(0.65, 0.0001)
	assert_float(loaded.announcement_volume).is_equal_approx(0.25, 0.0001)
	assert_bool(loaded.mono and loaded.quiet_nights and loaded.captions).is_true()
	assert_int(loaded.machine_sound).is_equal(SettingsData.MachineSound.WORKSHOP)
	assert_float(loaded.ui_scale).is_equal_approx(1.25, 0.0001)
	assert_str(loaded.language).is_equal("sk")
	assert_bool(loaded.reduced_motion).is_true()
	assert_bool(loaded.click_to_drag).is_true()
	assert_bool(loaded.part_keys).is_true()
	assert_bool(loaded.rule_pause).is_true()
	assert_bool(loaded.color_safe_palette).is_true()


func test_input_bindings_are_saved_as_events() -> void:
	var data: SettingsData = SettingsData.new()
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	data.set_binding("action_primary", [_key(KEY_K), pad])
	data.save_to(_path)
	var loaded: SettingsData = SettingsData.new()
	loaded.load_from(_path)
	assert_bool(loaded.input_bindings.has("action_primary")).is_true()
	var events: Array = loaded.input_bindings["action_primary"]
	assert_int(events.size()).is_equal(2)
	var key: InputEventKey = events[0]
	var button: InputEventJoypadButton = events[1]
	assert_int(key.physical_keycode).is_equal(KEY_K)
	assert_int(button.button_index).is_equal(JOY_BUTTON_Y)
	loaded.clear_bindings()
	assert_dict(loaded.input_bindings).is_empty()


func test_bad_values_are_clamped_or_replaced() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "master", 7.0)
	config.set_value("audio", "music", -3)
	config.set_value("video", "ui_scale", 99.0)
	config.set_value("game", "language", 5)
	config.set_value("audio", "sfx", NAN)
	config.set_value("audio", "machine_sound", 7)
	config.set_value("input", "move_up", "not events")
	config.set_value("input", "move_down", [1, 2])
	var data: SettingsData = SettingsData.new()
	data.read_config(config)
	assert_float(data.master_volume).is_equal(1.0)
	assert_float(data.music_volume).is_equal(0.0)
	assert_float(data.machine_volume).is_equal(1.0)
	assert_int(data.machine_sound).is_equal(SettingsData.MachineSound.WORKSHOP)
	assert_float(data.ui_scale).is_equal(SettingsData.UI_SCALE_MAX)
	assert_str(data.language).is_equal("")
	assert_dict(data.input_bindings).is_empty()


func test_the_one_volume_of_old_files_becomes_three() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "sfx", 0.3)
	var data: SettingsData = SettingsData.new()
	data.read_config(config)
	assert_float(data.machine_volume).is_equal_approx(0.3, 0.0001)
	assert_float(data.signal_volume).is_equal_approx(0.3, 0.0001)
	assert_float(data.interface_volume).is_equal_approx(0.3, 0.0001)


func test_garbage_file_keeps_defaults() -> void:
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("this is [not a config = = file")
	file.close()
	var data: SettingsData = SettingsData.new()
	data.load_from(_path)
	assert_float(data.master_volume).is_equal(1.0)


func test_reset_restores_defaults() -> void:
	var data: SettingsData = SettingsData.new()
	data.master_volume = 0.2
	data.language = "sk"
	data.set_binding("pause", [_key(KEY_P)])
	data.reset()
	assert_float(data.master_volume).is_equal(1.0)
	assert_str(data.language).is_equal("")
	assert_dict(data.input_bindings).is_empty()


func test_resolve_language() -> void:
	var supported: PackedStringArray = PackedStringArray(["en", "sk"])
	var data: SettingsData = SettingsData.new()
	assert_str(data.resolve_language("sk_SK", supported)).is_equal("sk")
	assert_str(data.resolve_language("de_DE", supported)).is_equal("en")
	data.language = "sk"
	assert_str(data.resolve_language("en_US", supported)).is_equal("sk")
	data.language = "xx"
	assert_str(data.resolve_language("en_US", supported)).is_equal("en")
	assert_str(data.resolve_language("en_US", PackedStringArray())).is_equal("en")


func test_no_window_makes_text_too_small() -> void:
	for window: Vector2 in [
		Vector2(1280, 720),
		Vector2(1280, 800),
		Vector2(1920, 1080),
		Vector2(2560, 1061),
		Vector2(2560, 1440),
		Vector2(3840, 2160)
	]:
		var stretch: float = minf(window.x / 1920.0, window.y / 1080.0)
		for wanted: float in [0.8, 0.9, 1.0, 1.25, 1.5]:
			var scale: float = SettingsData.legible_scale(wanted, window)
			assert_float(scale).is_greater_equal(wanted)
			var pixels: float = SettingsData.SMALLEST_TEXT * scale * stretch
			assert_float(pixels).is_greater_equal(SettingsData.LEAST_PIXELS - 0.001)
	assert_float(SettingsData.legible_scale(0.8, Vector2(1920, 1080))).is_equal(0.8)
	assert_float(SettingsData.legible_scale(1.0, Vector2(1280, 800))).is_equal_approx(1.0, 0.001)


func test_how_the_game_is_played_is_kept_and_nonsense_is_not() -> void:
	var data: SettingsData = SettingsData.new()
	data.play.camera_speed = 1.5
	data.play.edge_scroll = true
	data.play.vibration = false
	data.play.pause_away = false
	assert_int(data.save_to(_path)).is_equal(OK)
	var loaded: SettingsData = SettingsData.new()
	loaded.load_from(_path)
	assert_float(loaded.play.camera_speed).is_equal_approx(1.5, 0.001)
	assert_bool(loaded.play.edge_scroll).is_true()
	assert_bool(loaded.play.vibration or loaded.play.pause_away).is_false()
	loaded.reset()
	assert_bool(loaded.play.vibration).is_true()
	var config: ConfigFile = ConfigFile.new()
	for speed: Variant in ["fast", NAN, 99.0]:
		config.set_value(PlayData.SECTION, "camera_speed", speed)
		loaded.play.read_config(config)
		assert_float(loaded.play.camera_speed).is_between(PlayData.SLOWEST, PlayData.FASTEST)
