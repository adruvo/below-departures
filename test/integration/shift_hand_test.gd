extends GdUnitTestSuite

## In the real game: somebody on shift is called with the keys, the empty hand points for them, the
## clock waits, and the telephone rings in the hall.

const GAME: String = "res://src/game/game.tscn"
const AIRPORT: String = "costa_mirage"

var _runner: GdUnitSceneRunner
var _game: Game


func before_test() -> void:
	DevTools.force_automated = true
	var dir: String = create_temp_dir("shift_hand")
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	Career.keep(_fourth_day())
	_runner = scene_runner(GAME)
	await _runner.simulate_frames(3)
	_game = _runner.scene() as Game
	BotPlayer.prepare(_game.airport)


func after_test() -> void:
	DevTools.force_automated = false
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	get_tree().paused = false
	Settings.set_reduced_motion(false)
	Save.data = SaveMigrations.defaults()


## On the first days of an airport nobody has a reason to ring.
func _fourth_day() -> Airport:
	var airport: Airport = Airport.open(AIRPORT, 3)
	for past: int in 3:
		BotPlayer.prepare(airport)
		airport.order({"do": "open_day"})
		while airport.is_day():
			airport.run(200)
	return airport


func _open_day(second: int) -> void:
	_game.day.begin_day()
	while _game.airport.is_day() and _game.airport.now() < second:
		_game.airport.run(10)
	_game.reader.look_at_all()
	await _runner.simulate_frames(3)


func test_the_empty_hand_sends_somebody_on_shift() -> void:
	_game.port.orders.choose_shift(["ines_vidal"])
	await _open_day(5)
	assert_bool(_game.view.pace.paused).is_false()
	var page: ShiftPage = _game.shift.open()
	while not page.is_shown:
		await get_tree().process_frame
	assert_bool(_game.view.pace.paused).override_failure_message("the clock waits").is_true()
	(page.first as Button).pressed.emit()
	await _runner.simulate_frames(3)
	assert_bool(_game.shift.is_pointing()).is_true()
	assert_bool(_game.view.pace.paused).is_true()
	assert_str(_game.port.hand.sight).is_equal(tr("PERSON_INES_VIDAL_POINT"))
	# Nothing comes of a place without a gate, and she waits on.
	var gate: Vector2i = _good_gate()
	assert_bool(_game.tool.take_field.call(gate + Vector2i(0, 9))).is_true()
	assert_bool(_game.shift.is_pointing()).is_true()
	_game.tool.point_at(gate)
	assert_str(_game.shift.words()).contains("8 s")
	assert_bool(_game.tool.take_field.call(gate)).is_true()
	await _runner.simulate_frames(3)
	assert_bool(_game.shift.is_pointing()).is_false()
	assert_int(_game.reader.shift.waiting()).is_equal(0)
	assert_bool(_game.view.pace.paused).is_false()


func test_somebody_is_sent_with_a_pad_alone() -> void:
	_game.port.orders.choose_shift(["ines_vidal"])
	await _open_day(5)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD, InputGlyphs.Family.XBOX)
	var page: ShiftPage = _game.shift.open()
	while not page.is_shown:
		await get_tree().process_frame
	await _pad(JOY_BUTTON_A)
	assert_bool(_game.shift.is_pointing()).is_true()
	await _look_at(_good_gate())
	await _pad(JOY_BUTTON_A)
	assert_bool(_game.shift.is_pointing()).is_false()
	assert_int(_game.reader.shift.waiting()).is_equal(0)


func test_another_tool_ends_the_call() -> void:
	await _open_day(5)
	_game.shift.point_for("gustav_rehn")
	_game.tool.take_eraser()
	assert_bool(_game.shift.is_pointing()).is_false()


func test_the_telephone_rings_in_the_hall() -> void:
	var phone: PhoneView = _game.view.phone
	await _open_day(80)
	assert_bool(phone.is_ringing).is_false()
	while _game.reader.calls.now == null and _game.airport.is_day():
		_game.airport.run(10)
		_game.reader.look_at_all()
	await _runner.simulate_frames(3)
	var call: CallNow = _game.reader.calls.now
	assert_object(call).is_not_null()
	assert_bool(call.is_page()).is_false()
	assert_bool(phone.is_ringing).is_true()
	_game.port.orders.decide(call.id, call.answers[-1].id)
	_game.reader.look_at_all()
	await _runner.simulate_frames(3)
	assert_bool(phone.is_ringing).is_false()


func test_a_goose_sits_where_it_was_put() -> void:
	await _open_day(5)
	var goose: GooseView = _game.view.find_children("", "GooseView", true, false)[0]
	var event: Dictionary = {
		"type": "incident",
		"incident": "gustav_rehn",
		"stage": "begins",
		"cell": [4, 4],
		"effect": {"do": "sit"}
	}
	goose.handle(event)
	assert_object(goose._goose).is_not_null()
	event["stage"] = "ends"
	goose.handle(event)
	assert_object(goose._goose).is_null()


func _pad(button: JoyButton) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_pressed
		_game.get_viewport().push_input(event)
		await _runner.simulate_frames(2)


func _look_at(cell: Vector2i) -> void:
	_game.view.rig.look_at_cell(Vector2(cell), 24.0, AirportView.START_YAW)
	_game.view.rig.cut()
	await _runner.simulate_frames(2)


func _good_gate() -> Vector2i:
	for stand: int in _game.airport.stand_count():
		var cell: Vector2i = _game.airport.chute_cell(stand)
		if not _game.reader.shift.outlook("ines_vidal", cell).is_empty():
			return cell
	return Vector2i.ZERO
