extends GdUnitTestSuite

## Runs the real game scene: the first day with its hint, the night and its pages.

const GAME: String = "res://src/game/game.tscn"

var _runner: GdUnitSceneRunner


func before_test() -> void:
	DevTools.force_automated = true
	var dir: String = create_temp_dir("game")
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func after_test() -> void:
	DevTools.force_automated = false
	get_tree().paused = false
	Settings.set_reduced_motion(false)
	Save.data = SaveMigrations.defaults()


func _open() -> Game:
	_runner = scene_runner(GAME)
	await _runner.simulate_frames(3)
	return _runner.scene() as Game


func _open_veteran() -> Game:
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	return await _open()


func _key(key: Key) -> void:
	_runner.simulate_key_pressed(key)
	await _runner.await_input_processed()
	await _runner.simulate_frames(2)


## Opens the airport, whatever the game has to say about it.
func _open_day(game: Game) -> void:
	game.day.open_day()
	await _runner.simulate_frames(2)
	var question: Node = game.find_child("ConfirmDialog", true, false)
	if question != null:
		(question as ConfirmDialog).confirm_button().pressed.emit()
	await _runner.simulate_frames(2)
	assert_bool(game.airport.is_day()).is_true()


func _end_day(game: Game) -> void:
	while game.airport.is_day():
		game.airport.run(200)
	# The report comes after everything else that the end of a day leaves to the next pictures.
	while not game.view.errands.is_done():
		await _runner.simulate_frames(1)
	await _runner.simulate_frames(1)


func test_a_new_player_starts_in_a_running_day_with_a_hint() -> void:
	var game: Game = await _open()
	assert_bool(game.airport.is_day()).is_true()
	assert_str(game.ui().hint.current()).is_equal("HINT_SOON")
	while Fields.whole(game.airport.flights()[0], "checked_in") == 0:
		game.airport.run(4)
	await _runner.simulate_frames(30, 20)
	assert_str(game.ui().hint.current()).is_equal("HINT_WATCH")
	game.airport.run(int(Onboarding.WATCH_SECONDS) * Airport.TICKS_PER_SECOND)
	await _runner.simulate_frames(30, 20)
	assert_bool(game.view.pace.paused).is_true()
	assert_str(game.ui().hint.current()).is_equal("HINT_TAKE")
	game.tool.take_part("diverter")
	await _runner.simulate_frames(30, 20)
	assert_str(game.ui().hint.current()).is_equal("HINT_PLACE")
	game.tool.point_at(Onboarding.REPAIR_CELL)
	game.tool.press()
	await _runner.simulate_frames(30, 20)
	assert_str(game.ui().hint.current()).is_equal("HINT_RULE")
	var button: BaseButton = game.ui().part.sheet.answer_of_flight(0)
	button.pressed.emit()
	await _runner.simulate_frames(30, 20)
	assert_str(game.ui().hint.current()).is_equal("HINT_RUN")


func test_hints_end_with_the_day() -> void:
	var game: Game = await _open()
	await _end_day(game)
	await _runner.simulate_frames(30, 20)
	assert_str(game.ui().hint.current()).not_contains("HINT_")
	assert_bool(SaveProfile.has_seen_hint(Save.data, Onboarding.REPAIR)).is_true()


func test_keys_run_the_clock() -> void:
	var game: Game = await _open_veteran()
	assert_bool(game.airport.is_day()).is_false()
	BotPlayer.prepare(game.airport)
	await _key(KEY_SPACE)
	assert_bool(game.airport.is_day()).is_true()
	await _key(KEY_SPACE)
	assert_bool(game.view.pace.paused).is_true()
	await _key(KEY_1)
	assert_str(game.tool.kind).is_equal("belt")
	await _key(KEY_ESCAPE)
	assert_str(game.tool.kind).is_equal("")
	await _key(KEY_ESCAPE)
	assert_bool(get_tree().paused).is_true()
	assert_object(game.find_child("PausePage", true, false)).is_not_null()


func test_escape_puts_away_what_lies_open_before_it_opens_the_menu() -> void:
	var game: Game = await _open_veteran()
	var shell: Shell = game.ui()
	await _key(KEY_B)
	assert_bool(shell.blueprints.visible).is_true()
	await _key(KEY_ESCAPE)
	assert_bool(shell.blueprints.visible).is_false()
	assert_bool(get_tree().paused).is_false()
	shell.plan.chooser.toggle(shell.plan._port.read.flights()[0])
	await _key(KEY_ESCAPE)
	assert_bool(shell.plan.chooser.visible).is_false()
	BotPlayer.prepare(game.airport)
	await _open_day(game)
	await _key(KEY_TAB)
	assert_bool(shell.table.visible).is_true()
	await _key(KEY_ESCAPE)
	assert_bool(shell.table.visible).is_false()
	assert_bool(get_tree().paused).is_false()
	await _key(KEY_ESCAPE)
	assert_bool(get_tree().paused).is_true()


## A page is built in some frames before the player gets it.
func _until_shown(game: Game, name: String) -> void:
	for frame: int in 120:
		var page: Page = game.find_child(name, true, false)
		if page != null and page.is_shown:
			return
		await get_tree().process_frame
	fail("%s does not open" % name)


func test_the_night_leads_from_report_to_tomorrow() -> void:
	var game: Game = await _open_veteran()
	BotPlayer.prepare(game.airport)
	await _open_day(game)
	await _end_day(game)
	for page: String in ["ReportPage", "ContractPage", "UnlockPage"]:
		await _until_shown(game, page)
		# On an evening with two letters each one has a button.
		for press: int in 3:
			var there: Page = game.find_child(page, true, false)
			if there == null or there.is_queued_for_deletion():
				break
			await _key(KEY_ENTER)
			await await_millis(100)
	assert_object(game.find_child("UnlockPage", true, false)).is_null()
	assert_int(SaveProfile.day(Save.data, "puddleton")).is_equal(2)


func test_the_game_goes_on_from_its_save() -> void:
	var game: Game = await _open_veteran()
	await _open_day(game)
	game.airport.run(400)
	game.keeper.store()
	var before: float = game.airport.now()
	var again: Game = await _open()
	assert_float(again.airport.now()).is_equal_approx(before, 1.0)
	assert_bool(again.airport.is_day()).is_true()


func test_the_ring_of_tools_opens_for_a_pad() -> void:
	var game: Game = await _open_veteran()
	var trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_LEFT
	trigger.axis_value = 1.0
	Input.parse_input_event(trigger)
	await _runner.simulate_frames(3)
	assert_bool(game.ui().is_choosing()).is_true()


func test_the_day_pays_out_behind_the_report() -> void:
	var game: Game = await _open_veteran()
	BotPlayer.prepare(game.airport)
	await _open_day(game)
	await _end_day(game)
	await _runner.simulate_frames(80, 20)
	var books: Dictionary = game.airport.sim.books()
	var goal: int = Fields.whole(game.airport.map, "goal")
	var purse: PurseTag = game.ui().purse
	assert_str(purse.accessibility_name).contains(Amounts.money(Fields.whole(books, "money")))
	assert_str(purse.contracts_text()).is_equal("1/%d" % goal)


func test_the_game_asks_before_it_opens_a_hall_without_a_way() -> void:
	var game: Game = await _open_veteran()
	assert_array(game.airport.faults()).is_not_empty()
	await _key(KEY_SPACE)
	assert_bool(game.airport.is_day()).is_false()
	assert_object(game.find_child("ConfirmDialog", true, false)).is_not_null()
	await _key(KEY_ESCAPE)
	assert_bool(game.airport.is_day()).is_false()
	# Whoever says yes once is not asked the same again.
	await _open_day(game)
	await _end_day(game)
	var check: OpeningCheck = OpeningCheck.new()
	var worries: Array[Dictionary] = check.worries(game.airport)
	assert_array(worries).is_not_empty()
	check.wave_through(worries)
	assert_array(check.worries(game.airport)).is_empty()


func test_an_airport_nobody_can_read_is_asked_about_and_left_alone() -> void:
	Career.keep(Airport.open("puddleton", 4))
	Save.save_game()
	Save.finish()
	var path: String = Save.store.worlds.path_of(WorldFiles.name_of(0, "puddleton"))
	FileAccess.open(path, FileAccess.WRITE).store_string("half a fi")
	var game: Game = await _open()
	assert_object(game.airport).is_null()
	assert_object(game.find_child("ConfirmDialog", true, false)).is_not_null()
	await _runner.simulate_frames(10)
	assert_str(FileAccess.get_file_as_string(path)).is_equal("half a fi")


## The land it was built on is no more: its price is in the till, and the player hears of it once.
func test_an_update_that_took_something_away_is_told() -> void:
	Career.keep(Airport.open("puddleton", 4))
	Save.save_game()
	Save.finish()
	var path: String = Save.store.worlds.path_of(WorldFiles.name_of(0, "puddleton"))
	var saved: String = FileAccess.get_file_as_string(path)
	saved = RegEx.create_from_string('"revision":\\d+').sub(saved, '"revision":1')
	saved = saved.replace('"land":{', '"land":{"the_old_yard":500,')
	FileAccess.open(path, FileAccess.WRITE).store_string(saved.replace("500,}", "500}"))
	var game: Game = await _open()
	await _runner.simulate_frames(4)
	assert_int(game.airport.sim.money()).is_equal(Fields.whole(game.airport.map, "money") + 500)
	var dialog: ConfirmDialog = game.find_child("ConfirmDialog", true, false)
	assert_bool(dialog.cancel_button().visible).is_false()
	dialog.confirm_button().pressed.emit()
	game.keeper.store()
	Save.finish()
	assert_dict(Career.open_current().sim.settled()).is_empty()


func test_a_bug_in_the_rules_stops_the_game_and_the_last_save_stays() -> void:
	var game: Game = await _open_veteran()
	await _open_day(game)
	Save.finish()
	var path: String = Save.store.worlds.path_of(WorldFiles.name_of(0, "puddleton"))
	var before: String = FileAccess.get_file_as_string(path)
	assert_str(before).is_not_empty()
	game.airport.sim.break_down()
	await _runner.simulate_frames(20, 20)
	assert_bool(get_tree().paused).is_true()
	assert_object(game.find_child("ConfirmDialog", true, false)).is_not_null()
	game.keeper.store()
	Save.finish()
	assert_str(FileAccess.get_file_as_string(path)).is_equal(before)


func test_the_clock_waits_while_a_rule_is_open_in_the_first_days() -> void:
	var game: Game = await _open_veteran()
	BotPlayer.prepare(game.airport)
	await _open_day(game)
	var label: PartLabel = game.ui().part
	var pace: Pace = game.view.pace
	label.show_part(_some_diverter(game))
	await _runner.simulate_frames(3)
	assert_bool(pace.paused).is_true()
	label.show_part(Floors.NOWHERE)
	await _runner.simulate_frames(3)
	assert_bool(pace.paused).is_false()
	# Whoever stopped the clock before finds it stopped afterwards.
	pace.paused = true
	label.show_part(_some_diverter(game))
	await _runner.simulate_frames(3)
	label.show_part(Floors.NOWHERE)
	await _runner.simulate_frames(3)
	assert_bool(pace.paused).is_true()


func _some_diverter(game: Game) -> Vector2i:
	for y: int in game.airport.size.y:
		for x: int in game.airport.size.x:
			if game.airport.sim.part_at(Vector2i(x, y)).get("kind", "") == "diverter":
				return Vector2i(x, y)
	fail("There is no diverter")
	return Floors.NOWHERE
