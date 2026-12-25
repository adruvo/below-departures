extends GdUnitTestSuite
## The autoloads are thin, these tests prove they push values into the engine.

var _dir: String
var _device_changes: Array[int] = []
var _toasts: Array[String] = []


func before() -> void:
	_dir = create_temp_dir("autoloads")


func before_test() -> void:
	_device_changes = []
	_toasts = []
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	SaveStore.new(_dir.path_join("save.json")).delete_all()
	Save.use_path(_dir.path_join("save.json"))


func after() -> void:
	Settings.use_path(_dir.path_join("unused.cfg"))
	Settings.set_language("en")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _on_device(device: int) -> void:
	_device_changes.append(device)


func _on_toast(text: String) -> void:
	_toasts.append(text)


func _bus_db(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func test_audio_bus_layout() -> void:
	for bus: StringName in [&"Master", &"Music", &"Machine", &"Signals"]:
		assert_int(AudioServer.get_bus_index(bus)).is_greater_equal(0)
	assert_str(String(AudioServer.get_bus_send(AudioServer.get_bus_index(&"Signals")))).is_equal(
		"Master"
	)


func test_volume_settings_reach_the_buses() -> void:
	Settings.set_master_volume(0.5)
	Settings.set_music_volume(0.25)
	Settings.set_machine_volume(0.0)
	Settings.set_signal_volume(0.0)
	Settings.set_interface_volume(0.5)
	assert_float(_bus_db(&"Master")).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_float(_bus_db(&"Music")).is_equal_approx(
		linear_to_db(0.25) + SoundBuses.LEVELS[SoundBuses.MUSIC], 0.01
	)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Machine"))).is_true()
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Signals"))).is_true()
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Interface"))).is_false()
	Settings.set_machine_volume(1.0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Machine"))).is_false()
	for enabled: bool in [true, false]:
		Settings.set_mono(enabled)
		Settings.set_quiet_nights(enabled)
		assert_bool(AudioServer.is_bus_effect_enabled(0, SoundBuses.MONO)).is_equal(enabled)
		assert_bool(AudioServer.is_bus_effect_enabled(0, SoundBuses.QUIET)).is_equal(enabled)
	Settings.set_machine_sound(SettingsData.MachineSound.WORKSHOP)
	assert_bool(Audio.desk.has_tones).is_false()
	Settings.set_machine_sound(SettingsData.MachineSound.TONES)
	assert_bool(Audio.desk.has_tones).is_true()
	Settings.set_master_volume(9.0)
	assert_float(Settings.data.master_volume).is_equal(1.0)


func test_simple_settings_apply() -> void:
	Settings.set_ui_scale(1.25)
	assert_float(get_tree().root.content_scale_factor).is_equal_approx(1.25, 0.001)
	Settings.set_ui_scale(1.0)
	Settings.set_reduced_motion(true)
	assert_bool(Juice.reduced_motion).is_true()
	Settings.set_reduced_motion(false)
	Settings.set_color_safe_palette(true)
	assert_bool(Palette.color_safe).is_true()
	Settings.set_color_safe_palette(false)
	Settings.set_click_to_drag(true)
	assert_bool(Settings.data.click_to_drag).is_true()
	Settings.set_part_keys(true)
	assert_bool(Settings.data.part_keys).is_true()
	Settings.set_quality(PictureData.Quality.LOW)
	assert_int(Settings.data.picture.quality()).is_equal(PictureData.Quality.LOW)
	Settings.set_window(func(picture: PictureData) -> void: picture.frame_limit = 40)
	assert_int(Engine.max_fps).is_equal(40)
	Settings.set_window(func(picture: PictureData) -> void: picture.frame_limit = 0)
	assert_int(Engine.max_fps).is_equal(0)


func test_language_setting_changes_locale() -> void:
	Settings.set_language("sk")
	assert_str(TranslationServer.get_locale()).is_equal("sk")
	assert_str(Settings.current_language()).is_equal("sk")
	Settings.set_language("en")
	assert_str(tr("MENU_QUIT")).is_equal("Quit")


func test_settings_persist_and_are_applied_on_load() -> void:
	Settings.set_master_volume(0.4)
	Settings.set_language("sk")
	assert_int(Settings.save()).is_equal(OK)
	Settings.use_path(_dir.path_join("other.cfg"))
	assert_float(Settings.data.master_volume).is_equal(1.0)
	Settings.use_path(_dir.path_join("settings.cfg"))
	assert_float(Settings.data.master_volume).is_equal_approx(0.4, 0.001)
	assert_float(_bus_db(&"Master")).is_equal_approx(linear_to_db(0.4), 0.01)
	assert_str(TranslationServer.get_locale()).is_equal("sk")


func test_rebind_replaces_only_the_same_device_kind() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_K
	var before: String = InputGlyphs.action_text(&"undo", InputGlyphs.Device.GAMEPAD)
	Settings.rebind(&"undo", key)
	assert_str(InputGlyphs.action_text(&"undo", InputGlyphs.Device.KEYBOARD)).is_equal("K")
	assert_str(InputGlyphs.action_text(&"undo", InputGlyphs.Device.GAMEPAD)).is_equal(before)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	Settings.rebind(&"undo", pad)
	assert_str(InputGlyphs.action_text(&"undo", InputGlyphs.Device.GAMEPAD)).is_equal("Y")
	assert_str(InputGlyphs.action_text(&"undo", InputGlyphs.Device.KEYBOARD)).is_equal("K")
	Settings.rebind(&"no_such_action", key)


func test_bindings_survive_save_and_reset_restores_defaults() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_P
	Settings.rebind(&"pause", key)
	Settings.save()
	Settings.use_path(_dir.path_join("other.cfg"))
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("Escape")
	Settings.use_path(_dir.path_join("settings.cfg"))
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("P")
	Settings.reset_bindings()
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("Escape")
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.GAMEPAD)).is_equal("Start")


func test_reset_to_defaults() -> void:
	Settings.set_master_volume(0.1)
	Settings.set_reduced_motion(true)
	Settings.reset_to_defaults()
	assert_float(Settings.data.master_volume).is_equal(1.0)
	assert_bool(Juice.reduced_motion).is_false()
	assert_float(_bus_db(&"Master")).is_equal_approx(0.0, 0.01)


func test_save_autoload_round_trip() -> void:
	SaveProfile.store_airport(Save.data, "puddleton", 5, false, [0, 0, 0])
	Save.save_game()
	assert_bool(Save.finish()).is_true()
	Save.data = {}
	Save.load_game()
	assert_int(SaveProfile.day(Save.data, "puddleton")).is_equal(5)


func test_save_autoload_reports_recovery_with_a_toast() -> void:
	Events.toast_requested.connect(_on_toast)
	DirAccess.copy_absolute("res://test/fixtures/saves/corrupt.json", _dir.path_join("save.json"))
	Save.load_game()
	await get_tree().process_frame
	await get_tree().process_frame
	Events.toast_requested.disconnect(_on_toast)
	assert_array(_toasts).contains(["TOAST_SAVE_RESET"])
	assert_str(SaveProfile.current(Save.data)).is_equal("")


func test_sounds_reach_a_player_and_captions_their_reader() -> void:
	Audio.bank.finish()
	var lines: Array[String] = []
	var listen: Callable = func(line: String, _where: Vector2) -> void: lines.append(line)
	Audio.captioned.connect(listen)
	Audio.play(&"stamp")
	Audio.play(&"fuse", Vector2(3.0, 0.0))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(Audio.voices()).is_greater_equal(2)
	Audio.captioned.disconnect(listen)
	assert_array(lines).contains_exactly([tr("CAPTION_FUSE")])


func test_focus_that_a_screen_sets_itself_is_not_heard() -> void:
	# A sound of the test before may still have a stroke to come.
	Audio.desk.forget()
	Audio.quiet_ui(5.0)
	Audio.play(&"hint")
	assert_array(Audio.desk.advance(0.01)).is_empty()
	Audio.quiet_ui(0.0)


func test_captions_are_shown_only_to_those_who_want_them() -> void:
	var bar: CaptionBar = auto_free(CaptionBar.new())
	add_child(bar)
	bar.show_line("one", Vector2.ZERO)
	assert_int(bar.texts().size()).is_equal(0)
	Settings.set_captions(true)
	for line: String in ["one", "two", "two", "three", "four"]:
		bar.show_line(line, Vector2(0.2, 0.2))
	assert_array(Array(bar.texts())).contains_exactly(["two", "three", "four"])
	assert_str(CaptionBar.arrow_to(Vector2(0.9, -0.9))).is_equal("")
	assert_str(CaptionBar.arrow_to(Vector2(-2.0, 0.1))).is_equal("←")
	assert_str(CaptionBar.arrow_to(Vector2(0.0, 3.0))).is_equal("↓")
	bar._process(CaptionBar.SECONDS + 0.1)
	assert_int(bar.texts().size()).is_equal(0)


func test_buttons_get_ui_sounds_automatically() -> void:
	var button: Button = auto_free(Button.new())
	add_child(button)
	assert_int(button.pressed.get_connections().size()).is_equal(1)
	assert_int(button.focus_entered.get_connections().size()).is_equal(1)


func test_input_hints_follow_last_device() -> void:
	Events.input_device_changed.connect(_on_device)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	assert_str(InputHints.glyph(&"ui_accept")).is_equal("A")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	assert_str(InputHints.glyph(&"ui_accept")).is_equal("Enter")
	Events.input_device_changed.disconnect(_on_device)
	assert_array(_device_changes).is_equal(
		[InputGlyphs.Device.GAMEPAD, InputGlyphs.Device.KEYBOARD]
	)


func test_scene_router_knows_existing_scenes() -> void:
	assert_bool(ResourceLoader.exists(SceneRouter.MAIN_MENU)).is_true()
	assert_bool(ResourceLoader.exists(SceneRouter.GAME)).is_true()
	assert_bool(SceneRouter.is_transitioning).is_false()
	assert_str(str(ProjectSettings.get_setting("application/run/main_scene"))).is_equal(
		SceneRouter.MAIN_MENU
	)


func test_toast_shows_message_from_event_bus() -> void:
	Events.toast_requested.emit("TOAST_SAVE_RECOVERED")
	assert_str(SceneRouter.toast_text()).is_equal("TOAST_SAVE_RECOVERED")
