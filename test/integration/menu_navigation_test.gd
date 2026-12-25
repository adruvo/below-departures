extends GdUnitTestSuite
## Walks the real main menu scene with simulated keyboard and gamepad input.

const MENU: String = "res://src/game/menu/main_menu.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("menu_navigation")


func before_test() -> void:
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	LastRun.ended_badly = false


func after() -> void:
	Settings.set_reduced_motion(false)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _focused() -> String:
	var owner_control: Control = get_viewport().gui_get_focus_owner()
	return String(owner_control.name) if owner_control != null else ""


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(2)


func _pad(runner: GdUnitSceneRunner, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await runner.await_input_processed()
	await runner.simulate_frames(2)


func test_play_is_focused_first() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	assert_str(_focused()).is_equal("Continue")


func test_keyboard_moves_focus_down_and_up() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Settings")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Credits")
	await _key(runner, KEY_UP)
	assert_str(_focused()).is_equal("Settings")


func test_gamepad_moves_focus_and_switches_hints() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var hints: HintBar = runner.find_child("Hints")
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	assert_str(_focused()).is_equal("Settings")
	assert_array(Array(hints.shown_glyphs())).is_equal(["A", "B"])
	await _key(runner, KEY_UP)
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])


func test_enter_opens_settings_and_escape_returns_focus() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: SettingsPage = runner.find_child("SettingsPage")
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_instanceof(HSlider)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsPage", true, false)).is_null()
	assert_str(_focused()).is_equal("Settings")


func test_gamepad_a_opens_settings_and_b_closes_it() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_A)
	assert_object(runner.find_child("SettingsPage")).is_not_null()
	await _pad(runner, JOY_BUTTON_B)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsPage", true, false)).is_null()


func test_settings_slider_changes_volume_with_keyboard() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_LEFT)
	assert_float(Settings.data.master_volume).is_equal_approx(0.9, 0.001)
	await _key(runner, KEY_ESCAPE)
	var saved: SettingsData = SettingsData.new()
	saved.load_from(_dir.path_join("settings.cfg"))
	assert_float(saved.master_volume).is_equal_approx(0.9, 0.001)


func test_settings_focus_cannot_escape_to_the_menu_below() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: SettingsPage = runner.find_child("SettingsPage")
	for step: int in 45:
		await _key(runner, KEY_DOWN)
		var focused: Control = get_viewport().gui_get_focus_owner()
		assert_bool(focused != null and screen.is_ancestor_of(focused)).is_true()


func test_every_row_of_sound_answers_to_the_pad() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_A)
	for slider: int in 6:
		await _pad(runner, JOY_BUTTON_DPAD_LEFT)
		await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_DPAD_RIGHT)
	for switch: int in 3:
		await _pad(runner, JOY_BUTTON_DPAD_DOWN)
		await _pad(runner, JOY_BUTTON_A)
	await _pad(runner, JOY_BUTTON_B)
	var saved: SettingsData = SettingsData.new()
	saved.load_from(_dir.path_join("settings.cfg"))
	assert_float(saved.master_volume).is_equal_approx(0.95, 0.001)
	assert_float(saved.music_volume).is_equal_approx(0.75, 0.001)
	assert_float(saved.machine_volume).is_equal_approx(0.95, 0.001)
	assert_float(saved.signal_volume).is_equal_approx(0.95, 0.001)
	assert_float(saved.interface_volume).is_equal_approx(0.95, 0.001)
	assert_float(saved.announcement_volume).is_less(SettingsData.new().announcement_volume)
	assert_int(saved.machine_sound).is_equal(SettingsData.MachineSound.WORKSHOP)
	assert_bool(saved.quiet_nights and saved.mono and saved.captions).is_true()


func test_language_cycle_switches_texts_live() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_PAGEDOWN)
	await _key(runner, KEY_PAGEDOWN)
	await _walk_to_text(runner, "English")
	var cycle: OptionCycle = get_viewport().gui_get_focus_owner()
	assert_str(cycle.current_text()).is_equal("English")
	await _key(runner, KEY_RIGHT)
	assert_str(cycle.current_text()).is_equal("Slovenčina")
	assert_str(TranslationServer.get_locale()).is_equal("sk")
	assert_str(tr("MENU_PLAY")).is_equal("Hrať")
	await _key(runner, KEY_LEFT)
	assert_str(TranslationServer.get_locale()).is_equal("en")


func test_rebinding_a_key_from_the_settings_screen() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: SettingsPage = runner.find_child("SettingsPage")
	await _key(runner, KEY_PAGEUP)
	await _walk_to_text(runner, "D")
	var button: Button = get_viewport().gui_get_focus_owner()
	assert_str(button.text).is_equal("D")
	await _key(runner, KEY_ENTER)
	assert_bool(screen.is_listening()).is_true()
	await _key(runner, KEY_I)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	assert_str(InputGlyphs.action_text(&"camera_right", InputGlyphs.Device.KEYBOARD)).is_equal("I")
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_ESCAPE)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	Settings.reset_bindings()


func test_escape_asks_before_quitting_and_cancel_is_default() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_ESCAPE)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	assert_object(dialog).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.cancel_button())
	await _key(runner, KEY_LEFT)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.confirm_button())
	await _key(runner, KEY_RIGHT)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("ConfirmDialog", true, false)).is_null()
	assert_str(_focused()).is_equal("Continue")


func test_a_career_is_offered_to_continue() -> void:
	SaveProfile.store_airport(Save.data, "puddleton", 7, false, [0, 0, 0])
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var start: MenuRow = runner.find_child("Continue")
	assert_str(start.shown_text()).is_equal("NOW CONTINUE DAY 7")
	var label: Label = runner.find_child("Where")
	assert_str(label.text).is_equal("Puddleton Regional, day 7")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Airports")
	await _key(runner, KEY_ENTER)
	assert_object(runner.find_child("AirportsPage", true, false)).is_not_null()
	Save.data = SaveMigrations.defaults()


## Another language builds the board anew while the settings lie over it.
func test_the_focus_comes_back_after_the_language_changed() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	assert_object(runner.find_child("SettingsPage", true, false)).is_not_null()
	Settings.set_language("sk")
	await runner.simulate_frames(2)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(20)
	assert_str(_focused()).is_equal("Settings")
	Settings.set_language("en")


## Goes down until something with this text on it has the focus.
func _walk_to_text(runner: GdUnitSceneRunner, text: String) -> void:
	for step: int in 40:
		var focused: Control = get_viewport().gui_get_focus_owner()
		var cycle: OptionCycle = focused as OptionCycle
		var button: Button = focused as Button
		if cycle != null and cycle.current_text() == text:
			return
		if button != null and button.text == text:
			return
		await _key(runner, KEY_DOWN)


func test_the_board_is_away_while_the_tickets_lie_there() -> void:
	SaveProfile.open_airport(Save.data, "puddleton")
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(30)
	var menu: MainMenu = runner.scene() as MainMenu
	menu._on_chosen(&"airports")
	await runner.simulate_frames(12)
	assert_float(menu.board.modulate.a).is_equal(0.0)
	await _key(runner, KEY_ESCAPE)
	assert_float(menu.board.modulate.a).is_equal(1.0)
	assert_bool(menu.board.is_ancestor_of(get_viewport().gui_get_focus_owner())).is_true()


func test_a_game_that_stopped_offers_a_report_once() -> void:
	var folders: Array[String] = []
	HandIn.opener = folders.append
	LastRun.ended_badly = true
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(30)
	var menu: MainMenu = runner.scene() as MainMenu
	menu.board.row_of(&"report").pressed.emit()
	assert_int(folders.size()).is_equal(1)
	assert_bool(DirAccess.dir_exists_absolute(folders[0])).is_true()
	assert_object(menu.board.row_of(&"report")).is_null()
	HandIn.opener = HandIn.open_folder


func test_the_settings_and_the_pause_report_a_problem() -> void:
	var asked: Array[int] = []
	var settings: SettingsPage = auto_free(SettingsPage.create(asked.append.bind(1)))
	var pause: PausePage = auto_free(PausePage.create())
	pause.report_wanted.connect(asked.append.bind(2))
	for page: Page in [settings, pause] as Array[Page]:
		add_child(page)
		for frame: int in 6:
			await get_tree().process_frame
		for button: Button in page.find_children("*", "Button", true, false):
			if button.text == "PROBLEM_REPORT":
				button.pressed.emit()
	assert_array(asked).is_equal([1, 2])
