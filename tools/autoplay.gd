extends Node
## Scripted playtest through real input events, with a picture of every screen in out/autoplay/.
## Needs a real window (not --headless).
##
## Run: tools\autoplay.cmd                       every screen, the first repair, one night
##      tools\autoplay.cmd 1920x1080 career      every airport up to its goal, built by hand from
##                                               the plans of the solver bot
##      ... career airport=alpine_halt           only this airport
##      ... demo                                 the demo from its menu to its last page
## Exit code 0 means every step saw what it expected.

const OUT_DIR: String = "res://out/autoplay"
const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"
const MOST_DAYS: int = 26
## A landmark may cost one part in so many of the money.
const WELL_OFF: int = 3
## The quickest speed is not enough to sit through forty days; the test lets the clock of the
## engine run faster too.
const HASTE: float = 4.0
## As long as a page of the night may take to open.
const PAGE_SECONDS: float = 2.0
## As long as an airport may take to open on a busy machine.
const LOADING_SECONDS: float = 30.0
## As long as the menu slides in.
const MENU_SECONDS: float = 0.6
## Seconds of the day until the scripted player sees the smoke.
const MENDS_AFTER: float = 12.0
## Close enough to see the bags, far enough for all gates.
const DAY_DISTANCE: float = 66.0
## Seconds after which a day counts as stuck.
const LONGEST_DAY: float = 120.0
const Driver: GDScript = preload("res://tools/driver.gd")
const BuilderHand: GDScript = preload("res://tools/builder_hand.gd")

## Scenario name from --autoplay=NAME: "smoke", "career" or "demo".
var argument: String = "smoke"

var _shot_index: int = 0
var _failed: bool = false
var _driver: Driver = Driver.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_driver)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# Keeps Godot from importing the screenshots as project assets.
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	# Never touch the developer's real settings and save.
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	if OS.get_cmdline_user_args().has("quality=low"):
		# For machines without a graphics card.
		Settings.set_quality(SettingsData.Quality.LOW)
	Save.use_path(SAVE_PATH)
	get_tree().change_scene_to_file(SceneRouter.MAIN_MENU)
	await _driver.wait(3.0)
	match argument:
		"career":
			await _career()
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
	_expect_node("SettingsScreen")
	await _shot("settings")
	for step: int in 7:
		await _driver.key(KEY_DOWN)
	await _driver.key(KEY_RIGHT)
	await _driver.wait(0.2)
	await _shot("settings_slovak")
	await _driver.key(KEY_LEFT)
	for step: int in 9:
		await _driver.key(KEY_DOWN)
	await _shot("settings_controls")
	await _driver.pad(JOY_BUTTON_DPAD_DOWN)
	await _shot("settings_pad")
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.4)
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	_expect_node("CreditsScreen")
	await _shot("credits")
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.4)
	await _driver.key(KEY_UP)
	await _driver.key(KEY_UP)


func _start_game() -> void:
	var menu: MainMenu = get_tree().current_scene as MainMenu
	var start: Button = menu.get_node("%Continue")
	# The first frame of the menu can take longer than any wait; the buttons have no place before.
	await _driver.frames(3)
	await _driver.wait(MENU_SECONDS)
	await _driver.press(start)
	await _driver.until(func() -> bool: return _game() != null, LOADING_SECONDS)
	await _driver.wait(1.0)
	_expect_scene("Game")


## The five steps of the introduction.
func _repair(game: Game) -> void:
	await _shot("hint_watch")
	if not await _driver.until(func() -> bool: return game.view.pace.paused, 30.0):
		_fail("the introduction does not stop the time")
	await _driver.wait(0.3)
	await _shot("hint_take")
	await _driver.press(game.hud().bar.button_of("diverter"))
	var spot: Vector2 = _screen(game, Onboarding.REPAIR_CELL)
	await _driver.move(spot)
	await _driver.wait(0.5)
	await _shot("hint_place")
	await _driver.click(spot)
	await _driver.wait(0.5)
	await _shot("hint_rule")
	if game.hud().part.rule_editor() == null:
		_fail("placing a diverter does not open its rule")
		return
	await _driver.press(game.hud().part.rule_editor().button_of_flight(Onboarding.REPAIR_FLIGHT))
	await _driver.wait(0.4)
	await _shot("hint_run")
	await _driver.key(KEY_SPACE)
	await _driver.wait(0.3)
	if game.view.pace.paused:
		_fail("space does not run the time")
	await _driver.wait(8.0)
	await _shot("repaired")


func _walk_tools(game: Game) -> void:
	await _driver.key(KEY_SPACE)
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
	await _driver.press(game.hud().bar.button_of_tool("blueprint"))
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
	await _driver.press(game.hud().clock.speed_button(3))
	if not await _driver.until(func() -> bool: return not game.airport.is_day(), 90.0):
		_fail("the day does not end")


func _walk_night(game: Game) -> void:
	await _driver.wait(1.4)
	_expect_node("ReportScreen")
	await _shot("report")
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	_expect_node("ContractScreen")
	await _shot("contracts")
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	if _find_node("UnlockScreen") != null:
		await _shot("unlock")
		await _driver.key(KEY_ENTER)
		await _driver.wait(0.5)
	await _driver.wait(0.6)
	await _shot("night")
	await _driver.key(KEY_K)
	await _driver.wait(0.6)
	_expect_node("WorksScreen")
	await _shot("works")
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(0.4)
	game.view.rig.look_at_cell(Vector2(game.airport.size) * 0.5, 95.0, 34.0)
	await _driver.wait(0.8)
	await _shot("night_wide")


func _walk_pad(game: Game) -> void:
	await _driver.pad(JOY_BUTTON_Y)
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
	_expect_node("PauseMenu")
	await _shot("pause")
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.4)
	await _shot("pause_confirm")
	await _driver.key(KEY_RIGHT)
	await _driver.key(KEY_ENTER)
	await _driver.wait(2.5)
	_expect_scene("MainMenu")
	await _shot("menu_career")
	await _driver.key(KEY_DOWN)
	await _driver.key(KEY_ENTER)
	await _driver.wait(0.5)
	_expect_node("AirportSelect")
	await _shot("airports")
	for page: String in ["DailyScreen", "CodeDialog"]:
		await _driver.key(KEY_ESCAPE)
		await _driver.wait(0.4)
		await _driver.key(KEY_DOWN)
		await _driver.key(KEY_ENTER)
		await _driver.wait(0.5)
		_expect_node(page)
		await _shot(page.to_snake_case())


## Plays every airport from its first morning to its goal, or only the one named by airport=ID.
func _career() -> void:
	var airports: PackedStringArray = GameConfig.AIRPORTS
	for argument_word: String in OS.get_cmdline_user_args():
		if argument_word.begins_with("airport="):
			airports = PackedStringArray([argument_word.trim_prefix("airport=")])
	if airports[0] != GameConfig.AIRPORTS[0]:
		SaveProfile.open_airport(Save.data, airports[0])
		Save.save_game()
	await _start_game()
	for index: int in airports.size():
		var game: Game = _game()
		if game.airport.id != airports[index]:
			_fail("expected %s, got %s" % [airports[index], game.airport.id])
			return
		await _shot("%s_first_night" % game.airport.id)
		await _play_airport(game)
		if _failed or index == airports.size() - 1:
			return
		await _travel_on(game)


## The first airport to its goal, one day at the second, and the page that thanks.
func _demo() -> void:
	Edition.is_demo_forced = true
	await _start_game()
	await _play_airport(_game())
	if _failed:
		return
	await _travel_on(_game())
	var game: Game = _game()
	await _build_and_open(game)
	await _run_day(game, 1)
	await _driver.wait(1.3)
	await _driver.key(KEY_ENTER)
	if not await _driver.until(_is_open.bind("DemoEndScreen"), PAGE_SECONDS):
		_fail("the demo does not end after its last day")
		return
	await _driver.wait(0.5)
	await _shot("demo_end")
	var to_menu: Button = _find_node("DemoEndScreen").find_children("*", "Button", true, false)[0]
	await _driver.press(to_menu)
	await _driver.wait(2.5)
	_expect_scene("MainMenu")
	await _shot("demo_menu")


## Day after day until the goal is reached.
func _play_airport(game: Game) -> void:
	if game.airport.id == Onboarding.FIRST_AIRPORT:
		await _repair(game)
	else:
		await _build_and_open(game)
	for day: int in MOST_DAYS:
		await _run_day(game, day + 1)
		if _failed or await _spend_night(game):
			return
		await _build_and_open(game)
	_fail("%s was not finished in %d days" % [game.airport.id, MOST_DAYS])


## From the page with the goal to the next airport.
func _travel_on(game: Game) -> void:
	# The old game is freed on the way, so only its number is remembered.
	var old: int = game.get_instance_id()
	await _driver.key(KEY_ENTER)
	await _driver.until(
		func() -> bool: return _game() != null and _game().get_instance_id() != old, 8.0
	)
	await _driver.wait(1.5)
	await _pack()


## Takes along the first thing the last airport can pay for.
func _pack() -> void:
	var page: Node = _find_node("PackingScreen")
	if page == null:
		return
	await _shot("%s_packing" % _game().airport.id)
	for card: ChoiceCard in page.find_children("*", "ChoiceCard", true, false):
		if not card.disabled:
			await _driver.press(card)
			await _driver.wait(0.3)
			break
	if Fields.list(_game().airport.sim.books(), "gifts").is_empty():
		_fail("nothing was packed")
	var way_on: Button = page.find_children("*", "Button", true, false)[-1]
	await _driver.press(way_on)
	await _driver.wait(0.6)


func _build_and_open(game: Game) -> void:
	var hand: BuilderHand = BuilderHand.new(_driver, game)
	var missing: int = await hand.build(game.airport.sim.bot_plan())
	if missing > 0:
		await _shot("not_as_planned")
		_fail("%d parts are not as planned" % missing)
	await _driver.key(KEY_SPACE)
	if not game.airport.is_day():
		_fail("the airport did not open")


func _run_day(game: Game, day: int) -> void:
	_look_from_above(game)
	await _driver.press(game.hud().clock.speed_button(3))
	Engine.time_scale = HASTE
	var most: Array[int] = [0]
	var left: float = LONGEST_DAY
	while game.airport.is_day():
		if game.airport.now() > MENDS_AFTER and not game.airport.sim.failing().is_empty():
			await _mend(game)
		left -= _driver.passed() * 2.0
		if left <= 0.0:
			await _shot("stuck")
			_fail("day %d does not end" % day)
			break
		var bags: int = game.airport.sim.bag_count()
		if bags > most[0] + 12:
			most[0] = bags
			var picture: String = "%s_day%02d_busy" % [game.airport.id, day]
			await _shot(picture, picture)
		await _driver.frames(2)
	Engine.time_scale = 1.0


func _look_from_above(game: Game) -> void:
	var middle: Vector2 = Vector2(game.airport.size.x * 0.5, 5.0)
	game.view.rig.look_at_cell(middle, DAY_DISTANCE, 16.0)


## The smoking belt gets a new motor in the middle of the day, by hand.
func _mend(game: Game) -> void:
	Engine.time_scale = 1.0
	await _shot("%s_smoke" % game.airport.id)
	var hand: BuilderHand = BuilderHand.new(_driver, game)
	if not await hand.mend(Fields.cell(game.airport.sim.failing())):
		_fail("the smoking belt was not mended")
	_look_from_above(game)
	Engine.time_scale = HASTE


## Returns true when the airport is finished. The page with the goal is still open then.
func _spend_night(game: Game) -> bool:
	await _driver.wait(1.3)
	var report: Dictionary = Fields.group(game.airport.sim.books(), "report")
	if Fields.flag(report, "goal_is_new"):
		await _driver.wait(1.0)
		await _shot("%s_joy" % game.airport.id)
		await _driver.key(KEY_SPACE)
		await _driver.wait(0.6)
	print(
		(
			"%s day %d: %d of %d bags"
			% [
				game.airport.id,
				Fields.whole(report, "day"),
				Fields.whole(report, "delivered"),
				Fields.whole(report, "planned")
			]
		)
	)
	await _shot("%s_report_day%02d" % [game.airport.id, Fields.whole(report, "day")])
	var advice: Dictionary = game.airport.sim.bot_night()
	await _driver.key(KEY_ENTER)
	if Fields.flag(report, "goal_is_new"):
		if not await _driver.until(_is_open.bind("GoalScreen"), PAGE_SECONDS):
			_fail("the goal page of %s does not open" % game.airport.id)
			return false
		await _driver.wait(0.5)
		await _shot("%s_goal" % game.airport.id)
		return true
	await _choose("ContractScreen", &"contract", advice.get("contract"))
	var unlocks: Array = Fields.list(advice, "unlocks")
	var group: Variant = null if unlocks.is_empty() else unlocks[0]
	await _choose("UnlockScreen", &"group", group)
	for work: String in Fields.list(advice, "works"):
		await _build_work(game, work)
	await _build_landmark(game)
	return false


## Buys the first thing to look at as soon as it is a small part of the money. The bot never does.
func _build_landmark(game: Game) -> void:
	var money: int = Fields.whole(game.airport.sim.books(), "money")
	for work: Dictionary in WorkCatalog.of(game.airport):
		var is_look: bool = Fields.group(work, "gives")["what"] == "look"
		var is_cheap: bool = Fields.whole(work, "cost") * WELL_OFF <= money
		var order: Dictionary = {"do": "build", "work": work["id"]}
		if is_look and is_cheap and game.airport.sim.check(order).is_empty():
			await _build_work(game, str(work["id"]))
			return


## One building work, bought on its page like a player would.
func _build_work(game: Game, id: String) -> void:
	await _driver.key(KEY_K)
	await _choose("WorksScreen", &"work", id)
	var dialog: ConfirmDialog = _find_node("ConfirmDialog")
	if dialog == null:
		_fail("nobody asks before %s is paid" % id)
		return
	await _shot("%s_works" % game.airport.id)
	await _driver.press(dialog.confirm_button())
	await _driver.wait(0.5)
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(1.0)
	await _shot("%s_%s" % [game.airport.id, id])
	if not game.airport.sim.has_work(id):
		_fail("%s was not built" % id)


func _is_open(screen_name: String) -> bool:
	return _find_node(screen_name) != null


## Clicks the card with this value on a page of the night, or the button that skips the page.
func _choose(screen_name: String, meta: StringName, wanted: Variant) -> void:
	if not await _driver.until(_is_open.bind(screen_name), PAGE_SECONDS):
		if wanted != null:
			_fail("%s does not open" % screen_name)
		return
	await _driver.wait(0.3)
	var screen: Node = _find_node(screen_name)
	var choice: Control = null
	for node: Node in screen.find_children("*", "Button", true, false):
		if not node.has_meta(meta):
			if choice == null and wanted == null:
				choice = node
		elif wanted != null and str(node.get_meta(meta)) == str(wanted):
			choice = node
	if choice == null:
		_fail("%s does not offer %s" % [screen_name, wanted])
		return
	await _driver.press(choice)
	await _driver.wait(0.5)


func _game() -> Game:
	return get_tree().current_scene as Game


func _screen(game: Game, cell: Vector2i) -> Vector2:
	var hand: BuilderHand = BuilderHand.new(_driver, game)
	return hand.screen(cell)


## Saves a picture. With a `file` name of its own the same one is written again.
func _shot(label: String, file: String = "") -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if file.is_empty():
		_shot_index += 1
		file = "%02d_%s" % [_shot_index, label]
	var path: String = "%s/%s.png" % [OUT_DIR, file]
	var error: Error = image.save_png(ProjectSettings.globalize_path(path))
	if error != OK:
		_fail("cannot save %s" % path)


func _expect_scene(scene_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != scene_name:
		_fail("expected scene %s, got %s" % [scene_name, scene.name if scene != null else "null"])


func _expect_node(node_name: String) -> void:
	if _find_node(node_name) == null:
		_fail("expected %s on screen" % node_name)


func _find_node(node_name: String) -> Node:
	return get_tree().current_scene.find_child(node_name, true, false)


func _fail(message: String) -> void:
	_failed = true
	printerr("AUTOPLAY FAILED: %s" % message)
