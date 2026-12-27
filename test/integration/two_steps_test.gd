extends GdUnitTestSuite

## In the real game: what a player does all day is two steps away for a mouse, a keyboard and a pad.
## The parts have a test of their own, see shell_test.

const GAME: String = "res://src/game/game.tscn"

var _runner: GdUnitSceneRunner
var _game: Game


func before_test() -> void:
	DevTools.force_automated = true
	var dir: String = create_temp_dir("two_steps")
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	_runner = scene_runner(GAME)
	await _runner.simulate_frames(3)
	_game = _runner.scene() as Game
	BotPlayer.prepare(_game.airport)


func after_test() -> void:
	DevTools.force_automated = false
	get_tree().paused = false
	Settings.set_reduced_motion(false)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	Save.data = SaveMigrations.defaults()


func _open_day() -> void:
	_game.day.begin_day()
	_game.reader.look_at_all()
	await _runner.simulate_frames(3)


func _press(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await _runner.simulate_frames(2)


func _focus() -> Control:
	return get_tree().root.gui_get_focus_owner()


## Somebody rings, though no airport has a call on its first day.
func _ring() -> void:
	var call: CallNow = CallNow.new()
	call.words = "Will you hold the door?"
	call.until = _game.airport.now() + 15.0
	call.patience = 15.0
	call.answers.append(AnswerNow.new())
	_game.reader._looks[AirportReader.CALLS] = func() -> void: pass
	_game.reader.calls.now = call
	_game.reader.changed.emit(AirportReader.CALLS)


func test_a_call_stops_the_run_and_the_key_for_trouble_picks_it_up() -> void:
	await _open_day()
	var pace: Pace = _game.view.pace
	pace.level = 3
	_ring()
	await _runner.simulate_frames(3)
	assert_int(pace.level).is_equal(0)
	assert_bool(pace.paused).override_failure_message("the first days wait").is_true()
	await _press(&"show_trouble")
	assert_object(_focus()).is_same(_game.ui().call.answer_button(0))
	_game.reader.calls.now = null
	_game.reader.changed.emit(AirportReader.CALLS)
	await _runner.simulate_frames(3)
	assert_bool(pace.paused).is_false()
	assert_bool(_game.ui().call.visible).is_false()


func test_trouble_is_one_step_away() -> void:
	await _open_day()
	var worry: WorryNow = WorryNow.new()
	worry.title = "Here"
	worry.cell = Vector2i(6, 6)
	_game.reader._looks[AirportReader.WORRIES] = func() -> void: pass
	_game.reader.worries.worst = worry
	_game.reader.changed.emit(AirportReader.WORRIES)
	var went: Array[Vector2i] = []
	_game.port.stage.place_wanted.connect(func(cell: Vector2i) -> void: went.append(cell))
	await _press(&"show_trouble")
	assert_array(went).is_equal([worry.cell])


func test_the_board_of_the_day_opens_with_one_key() -> void:
	await _open_day()
	await _press(&"show_board")
	assert_bool(_game.ui().table.visible).is_true()
	await _press(&"show_board")
	assert_bool(_game.ui().table.visible).is_false()


## A rule: the part, then what leaves there. The key of the label gives the focus as well.
func test_a_rule_is_two_steps_away() -> void:
	var cell: Vector2i = _some_diverter()
	_game.tool.look_at_part(cell)
	await _runner.simulate_frames(3)
	var sheet: RuleSheet = _game.ui().part.sheet
	assert_bool(_game.ui().part.visible).is_true()
	var before: String = _rule_at(cell)
	sheet.answers()[0].pressed.emit()
	assert_str(_rule_at(cell)).is_not_equal(before)


## Buttons that move under the mouse are pressed by mistake.
func test_the_label_holds_still_while_answers_are_picked() -> void:
	_game.tool.look_at_part(_some_diverter())
	await _runner.simulate_frames(6)
	var label: PartLabel = _game.ui().part
	var frame: Rect2 = label.get_global_rect()
	for question: StringName in [&"kind", &"flight", &"status"]:
		label.sheet.ask(question)
		await _runner.simulate_frames(4)
		assert_vector(label.get_global_rect().size).is_equal(frame.size)
		for index: int in 2:
			label.sheet.answers()[index].pressed.emit()
			await _runner.simulate_frames(4)
			assert_vector(label.get_global_rect().size).is_equal(frame.size)
			assert_vector(label.get_global_rect().position).is_equal(frame.position)
	label.close()


func test_a_rule_is_two_steps_away_without_a_mouse() -> void:
	var cell: Vector2i = _some_diverter()
	_game.tool.point_at(cell)
	_game.tool.open_with_key()
	await _runner.simulate_frames(3)
	var answers: Array[AnswerButton] = _game.ui().part.sheet.answers()
	assert_object(_focus()).is_same(answers[0])
	var before: String = _rule_at(cell)
	await _press(&"ui_accept")
	assert_str(_rule_at(cell)).is_not_equal(before)


## A gate: the plate of the flight, then the gate.
func test_another_gate_is_two_steps_away() -> void:
	InputHints.set_device(InputGlyphs.Device.GAMEPAD, InputGlyphs.Family.XBOX)
	var flight: FlightNow = _game.reader.flights()[0]
	var chooser: GateChooser = _game.ui().plan.chooser
	chooser.toggle(flight)
	assert_bool(chooser.is_ancestor_of(_focus())).is_true()
	var free: int = -1
	for choice: GateChoice in _game.reader.gates.choices(flight):
		if choice.can_be_taken() and choice.gate != flight.gate:
			free = choice.gate
			break
	assert_int(free).is_greater_equal(0)
	UiOverlay.focus(chooser.gate_button(free))
	await _press(&"ui_accept")
	_game.reader.look_at_all()
	assert_int(flight.gate).is_equal(free)


func _some_diverter() -> Vector2i:
	for y: int in _game.airport.size.y:
		for x: int in _game.airport.size.x:
			if _game.airport.sim.part_at(Vector2i(x, y)).get("kind", "") == "diverter":
				return Vector2i(x, y)
	fail("There is no diverter")
	return Floors.NOWHERE


func _rule_at(cell: Vector2i) -> String:
	return str(_game.airport.sim.part_at(cell))
