extends GdUnitTestSuite

## A day that was left, and one that shall begin once more.

const GAME: String = "res://src/game/game.tscn"

var _runner: GdUnitSceneRunner


func before_test() -> void:
	DevTools.force_automated = true
	var dir: String = create_temp_dir("resume")
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	Session.play_career()


func after_test() -> void:
	DevTools.force_automated = false
	get_tree().paused = false
	Settings.set_reduced_motion(false)
	Save.data = SaveMigrations.defaults()


func _open() -> Game:
	_runner = scene_runner(GAME)
	await _runner.simulate_frames(3)
	return _runner.scene() as Game


func test_a_day_that_was_left_goes_on_paused() -> void:
	var game: Game = await _open()
	game.day.begin_day()
	game.airport.run(400)
	game.keeper.store()
	game = await _open()
	assert_bool(game.airport.is_day()).is_true()
	assert_bool(game.view.pace.paused).is_true()


func test_a_day_begins_again_as_it_was_in_the_morning() -> void:
	var game: Game = await _open()
	game.day.begin_day()
	var money: int = game.reader.till.money
	game.airport.run(400)
	game.airport.order({"do": "edit", "remove": [Onboarding.REPAIR_CELL], "place": []})
	game.keeper.store()
	assert_bool(Career.begin_day_again(game.airport)).is_true()
	game.is_closing = true
	game = await _open()
	assert_bool(game.airport.is_day()).is_true()
	assert_float(game.airport.now()).is_less(1.0)
	assert_int(Fields.whole(game.airport.sim.books(), "money")).is_equal(money)
	assert_bool(game.airport.sim.part_at(Onboarding.REPAIR_CELL).is_empty()).is_false()


func test_only_a_day_can_begin_again() -> void:
	var game: Game = await _open()
	assert_bool(game.airport.is_day()).is_false()
	assert_bool(Career.begin_day_again(game.airport)).is_false()


func test_bags_are_there_wherever_one_looks_while_time_stands_still() -> void:
	var game: Game = await _open()
	game.day.begin_day()
	game.airport.run(600)
	await _runner.simulate_frames(20, 20)
	game.view.pace.paused = true
	await _runner.simulate_frames(3)
	for cell: Vector2i in [Vector2i(40, 18), Vector2i(2, 5)]:
		game.view.rig.look_at_cell(Vector2(cell), 14.0, AirportView.START_YAW)
		game.view.rig.cut()
		await _runner.simulate_frames(3)
		assert_bool(game.view._window.encloses(game.view.rig.window().grow(-3.0))).is_true()
		assert_bool(game.view.pace.is_ahead).is_false()
