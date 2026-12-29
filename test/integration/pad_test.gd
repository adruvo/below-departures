extends GdUnitTestSuite

## The game with nothing but a pad: every press goes the way of a real one, through the whole tree.

const GAME: String = "res://src/game/game.tscn"
const SPLIT: Vector2i = Onboarding.REPAIR_CELL

var _runner: GdUnitSceneRunner
var _game: Game


func before_test() -> void:
	DevTools.force_automated = true
	var dir: String = create_temp_dir("pad")
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)


func after_test() -> void:
	DevTools.force_automated = false
	get_tree().paused = false
	Settings.reset_to_defaults()
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	Save.data = SaveMigrations.defaults()


func _open() -> void:
	_runner = scene_runner(GAME)
	await _runner.simulate_frames(3)
	_game = _runner.scene() as Game


func _pad(button: JoyButton) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_pressed
		_game.get_viewport().push_input(event)
		await _runner.simulate_frames(2)


## Turns the camera so that the middle of the picture, which is the pointer of a pad, lies there.
func _look_at(cell: Vector2i) -> void:
	_game.view.rig.look_at_cell(Vector2(cell), 24.0, AirportView.START_YAW)
	_game.view.rig.cut()
	await _runner.simulate_frames(2)


func _flights_of_rule() -> Array:
	return Fields.list(RuleText.rule_of(_game.airport.sim.part_at(SPLIT)), "flights")


## A hold bar on the first free field of the first hall.
func _lay_a_bar() -> Vector2i:
	var hold: Dictionary = {"hold": HoldNow.new().to_fields()}
	for y: int in range(4, _game.airport.size.y):
		for x: int in range(4, _game.airport.size.x):
			var spec: Dictionary = {"kind": "hold_bar", "cell": [x, y], "dir": "east"}
			spec["config"] = hold
			if _game.airport.order({"do": "edit", "remove": [], "place": [spec]}).is_empty():
				return Vector2i(x, y)
	return Floors.NOWHERE


func _step() -> String:
	await _runner.simulate_frames(30, 20)
	return _game.ui().hint.current()


func test_the_first_repair_with_a_pad_alone() -> void:
	await _open()
	while Fields.whole(_game.airport.flights()[0], "checked_in") == 0:
		_game.airport.run(4)
	await _step()
	_game.airport.run(int(Onboarding.WATCH_SECONDS) * Airport.TICKS_PER_SECOND)
	assert_str(await _step()).is_equal("HINT_TAKE")
	assert_int(_marks_on(_game.ui().hint).size()).is_greater(0)
	_game.tool.take_part("diverter")
	assert_str(await _step()).is_equal("HINT_PLACE")
	await _look_at(SPLIT)
	await _pad(JOY_BUTTON_A)
	assert_str(await _step()).is_equal("HINT_RULE")
	assert_str(_game.tool.kind).override_failure_message("the hand is empty again").is_empty()
	assert_bool(_game.ui().part.visible).is_true()
	await _pad(JOY_BUTTON_A)
	assert_array(_flights_of_rule()).is_equal([0])
	assert_bool(_game.ui().part.visible).is_true()
	assert_str(await _step()).is_equal("HINT_RUN")
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_DPAD_UP)
	assert_bool(_game.view.pace.paused).is_false()


func test_a_rule_at_night_with_a_pad_alone() -> void:
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	await _open()
	var spec: Dictionary = {"kind": "diverter", "cell": SPLIT, "dir": "east"}
	_game.airport.order({"do": "edit", "remove": [SPLIT], "place": [spec]})
	assert_str(str(_game.airport.sim.part_at(SPLIT).get("kind"))).is_equal("diverter")
	await _look_at(SPLIT)
	await _pad(JOY_BUTTON_A)
	assert_bool(_game.ui().part.visible).is_true()
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	assert_array(_flights_of_rule()).is_equal([1])
	# The same press must not reach the floor, where it would open the card anew.
	assert_object(_game.get_viewport().gui_get_focus_owner()).is_same(
		_game.ui().part.sheet.answer_of_flight(1)
	)


## The question of a hold bar goes out into the hall and its answer comes back.
func test_a_bar_is_tied_to_a_field_with_a_pad_alone() -> void:
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	SaveProfile.open_airport(Save.data, "meridian")
	await _open()
	# The card of the first evening lies on the table, and nothing on it asks for more than a nod.
	await _pad(JOY_BUTTON_A)
	var bar: Vector2i = _lay_a_bar()
	await _look_at(bar)
	await _pad(JOY_BUTTON_A)
	assert_bool(_game.ui().part.visible).is_true()
	for step: int in HoldNow.TITLES.keys().find(HoldNow.FIELD):
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	assert_bool(_game.ui().part.is_picking).is_true()
	var field: Vector2i = bar + Vector2i(2, 0)
	await _look_at(field)
	await _pad(JOY_BUTTON_A)
	var now: HoldNow = HoldNow.read(_game.airport.sim.part_at(bar))
	assert_str(String(now.by)).is_equal(String(HoldNow.FIELD))
	assert_vector(now.cell).is_equal(field)
	assert_bool(_game.ui().part.visible).is_true()


func test_a_pad_that_goes_away_pauses_the_day() -> void:
	await _open()
	assert_bool(_game.airport.is_day()).is_true()
	Input.joy_connection_changed.emit(0, false)
	assert_bool(get_tree().paused).is_true()


func test_whoever_does_not_want_it_is_not_paused() -> void:
	Settings.set_play(func(play: PlayData) -> void: play.pause_away = false)
	await _open()
	Input.joy_connection_changed.emit(0, false)
	assert_bool(get_tree().paused).is_false()


func test_the_hands_feel_what_was_built_and_what_was_not() -> void:
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	await _open()
	var rumble: PadRumble = _game.find_children("*", "PadRumble", true, false)[0]
	_game.tool.refused.emit("no_ground")
	assert_vector(rumble.last).is_equal(PadRumble.REFUSED)
	Settings.set_play(func(play: PlayData) -> void: play.vibration = false)
	_game.tool.built.emit([], 0)
	assert_vector(rumble.last).is_equal(PadRumble.REFUSED)


static func _marks_on(note: Node) -> Array[Node]:
	return note.find_children("*", "KeyMark", true, false).filter(
		func(mark: Node) -> bool: return (mark as Control).is_visible_in_tree()
	)
