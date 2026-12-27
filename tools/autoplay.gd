extends "res://tools/career_playtest.gd"
## Scripted playtest through real input events, with a picture of every screen in out/autoplay/.
## Needs a real window (not --headless).
##
## Run: tools\autoplay.cmd                       every screen, the first repair, one night
##      tools\autoplay.cmd 1920x1080 career      every airport up to its goal, built by hand from
##                                               the plans of the solver bot
##      ... career airport=alpine_halt           only this airport
##      ... demo                                 the demo from its menu to its last page
## Exit code 0 means every step saw what it expected.

const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"

## Scenario name from --autoplay=NAME: "smoke", "career", "night" or "demo".
var argument: String = "smoke"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_driver)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# Keeps Godot from importing the screenshots as project assets.
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	# Never touch the developer's real settings and save.
	if FileAccess.file_exists(SETTINGS_PATH):
		DirAccess.remove_absolute(SETTINGS_PATH)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	if OS.get_cmdline_user_args().has("quality=low"):
		# For machines without a graphics card.
		Settings.set_quality(PictureData.Quality.LOW)
	Save.use_path(SAVE_PATH)
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	get_tree().change_scene_to_file(SceneRouter.MAIN_MENU)
	await _driver.wait(3.0)
	match argument:
		"career":
			await _career()
		"night":
			await _night()
		"demo":
			await _demo()
		_:
			await _smoke()
	if not _failed:
		print("AUTOPLAY OK: %d screenshots in %s" % [_shot_index, OUT_DIR])
	get_tree().quit(1 if _failed else 0)


func _smoke() -> void:
	await _walk_menu()
	await _start_game()
	var game: Game = _game()
	await _repair(game)
	await _walk_tools(game)
	await _finish_day(game)
	await _walk_night(game)
	await _walk_pad(game)
	await _walk_pause()


func _walk_menu() -> void:
	_expect_scene("MainMenu")
	await _shot("menu")
	await _driver.key(KEY_DOWN)
	await _shot("menu_focus")
	await _driver.pad(JOY_BUTTON_DPAD_UP)
	await _shot("menu_pad")
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	_expect_node("SettingsPage")
	await _shot("settings")
	await _driver.key(KEY_PAGEDOWN)
	await _shot("settings_picture")
	await _driver.key(KEY_PAGEDOWN)
	await _driver.key(KEY_RIGHT)
	await _driver.wait(0.2)
	await _shot("settings_slovak")
	await _driver.key(KEY_LEFT)
	await _driver.key(KEY_PAGEDOWN)
	await _shot("settings_controls")
	await _driver.pad(JOY_BUTTON_DPAD_DOWN)
	await _shot("settings_pad")
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.4)
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	_expect_node("CreditsPage")
	await _shot("credits")
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.4)
	await _driver.key(KEY_UP)
	await _driver.key(KEY_UP)


func _walk_tools(game: Game) -> void:
	await _open_airport(game)
	await _driver.key(KEY_1)
	await (
		_driver
		. drag(
			[
				_screen(game, Vector2i(3, 11)),
				_screen(game, Vector2i(6, 11)),
				_screen(game, Vector2i(9, 11)),
				_screen(game, Vector2i(9, 9)),
			]
		)
	)
	await _shot("belt_dragged")
	if game.airport.sim.part_at(Vector2i(9, 10)).is_empty():
		_fail("dragging a belt did not build it")
	await _driver.key(KEY_Z, true)
	if not game.airport.sim.part_at(Vector2i(9, 10)).is_empty():
		_fail("undo did not take the belt back")
	await _driver.key(KEY_Y, true)
	await _driver.key(KEY_C)
	await _driver.drag([_screen(game, Vector2i(2, 10)), _screen(game, Vector2i(10, 12))])
	await _driver.move(_screen(game, Vector2i(18, 9)))
	await _driver.wait(0.2)
	await _shot("copy_in_hand")
	await _driver.press(game.ui().tool_button("blueprint"))
	await _driver.wait(0.3)
	await _shot("blueprints")
	await _driver.key(KEY_ESCAPE)
	await _driver.key(KEY_ESCAPE)
	await _driver.key(KEY_H)
	await _driver.wait(0.6)
	await _shot("heat_map")
	await _driver.key(KEY_H)
	await _driver.key(KEY_SPACE)


func _finish_day(game: Game) -> void:
	await _driver.press(game.ui().speed_button(3))
	if not await _driver.until(func() -> bool: return not game.airport.is_day(), 90.0):
		_fail("the day does not end")


func _walk_night(game: Game) -> void:
	await _driver.wait(1.4)
	_expect_node("ReportPage")
	await _shot("report")
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	_expect_node("ContractPage")
	await _shot("contracts")
	# Each letter of the evening has a button of its own.
	for press: int in 4:
		if _is_open("ContractPage"):
			await _driver.key(KEY_ENTER)
			await _driver.wait(1.0)
	# The stamp of the first day buys something, and the page for it comes after the signature.
	if await _driver.until(_is_open.bind("UnlockPage"), PAGE_SECONDS):
		await _driver.wait(0.4)
		await _shot("unlock")
		await _driver.key(KEY_ENTER)
		await _driver.wait(0.5)
	await _driver.wait(0.6)
	await _shot("night")
	# Nobody builds before the evening on which the town comes with its plans.
	await _driver.key(KEY_K)
	await _driver.wait(0.6)
	if _is_open("WorksPage"):
		_fail("the building works are open before their evening")
	game.view.rig.look_at_cell(Vector2(game.airport.size) * 0.5, 95.0, 34.0)
	await _driver.wait(0.8)
	await _shot("night_wide")


func _walk_pad(game: Game) -> void:
	await _driver.trigger(JOY_AXIS_TRIGGER_LEFT)
	await _driver.wait(0.3)
	await _shot("pad_ring")
	await _driver.pad(JOY_BUTTON_DPAD_RIGHT)
	await _driver.pad(JOY_BUTTON_A)
	await _driver.wait(0.3)
	if game.tool.mode != BuildTool.Mode.PART:
		_fail("the ring of tools gave no part")
	await _shot("pad_tool")
	await _driver.pad(JOY_BUTTON_B)


func _walk_pause() -> void:
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.5)
	_expect_node("PausePage")
	await _shot("pause")
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_ENTER)
	await _driver.wait(2.5)
	_expect_scene("MainMenu")
	await _shot("menu_career")
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	_expect_node("AirportsPage")
	await _shot("airports")
	for page: String in ["DailyPage", "CodePage"]:
		await _driver.key(KEY_ESCAPE)
		await _driver.wait(0.4)
		await _driver.key(KEY_DOWN)
		await _driver.key(KEY_ENTER)
		await _driver.wait(0.5)
		_expect_node(page)
		await _shot(page.to_snake_case())
