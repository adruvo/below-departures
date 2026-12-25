extends GdUnitTestSuite

## What the interface answers, and that it never answers with something nobody can read.

var _canvas: SubViewport
var _shell: Shell
var _airport: Airport
var _port: Port
var _tool: BuildTool


func before() -> void:
	Settings.use_path(create_temp_dir("shell_answers").path_join("settings.cfg"))


func before_test() -> void:
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	_canvas = auto_free(SubViewport.new())
	_canvas.size = Vector2i(1920, 1080)
	add_child(_canvas)
	_airport = Airport.open("meridian", 1)
	_tool = BuildTool.new(_airport)
	_port = Port.new(_airport)
	_shell = Shell.new()
	_shell.set_up(_port)
	ShellLink.set_up_panels(_shell, _tool)
	_canvas.add_child(_shell)
	_port.hand.part_wanted.connect(func(kind: String) -> void: _port.hand.hold(Hand.PART, kind))
	_port.hand.tool_wanted.connect(func(tool: StringName) -> void: _port.hand.hold(tool, ""))
	_port.read.shop.offer(Array(PartCatalog.kinds()))
	_port.read.changed.emit(AirportReader.SHOP)
	await _settle()


func after_test() -> void:
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _settle() -> void:
	for frame: int in 3:
		_shell.advance(0.0)
		await await_idle_frame()


func _mouse(at: Vector2, is_pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = is_pressed
	_canvas.push_input(event, true)


func _click(control: Control) -> void:
	var at: Vector2 = control.get_global_rect().get_center()
	_mouse(at, true)
	_mouse(at, false)
	await _settle()


func _key(code: Key, shift: bool = false) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = is_pressed
		_canvas.push_input(event)


## A key of the table of texts is nothing a player should ever read.
func test_no_tip_is_a_key() -> void:
	_airport.order({"do": "open_day"})
	_shell.refresh()
	await _settle()
	var seen: int = 0
	for node: Node in _shell.find_children("*", "Control", true, false):
		var control: Control = node
		var words: String = control.tooltip_text
		if words.is_empty():
			continue
		seen += 1
		if control.can_auto_translate():
			words = control.tr(words)
		(
			assert_bool(words == words.to_upper() and words.contains("_"))
			. override_failure_message("%s says %s" % [control.get_path(), words])
			. is_false()
		)
	assert_int(seen).is_greater(3)


func test_a_jam_at_the_highest_speed_does_not_stretch_the_bar() -> void:
	_airport.order({"do": "open_day"})
	_port.stage.show_pace(false, Pace.SPEEDS.size() - 1, false, false)
	await _settle()
	var height: float = _shell.clock.size.y
	_port.stage.show_pace(false, Pace.SPEEDS.size() - 1, false, true)
	await _settle()
	assert_float(_shell.clock.size.y).is_equal(height)


func test_a_number_on_the_board_is_a_gate_and_never_a_part() -> void:
	_airport.order({"do": "open_day"})
	_airport.run(20)
	_shell.refresh()
	await _settle()
	await await_millis(300)
	await _click(_shell.rail.more_button())
	await _settle()
	assert_bool(_shell.table.visible).is_true()
	_key(KEY_3)
	assert_bool(_port.hand.is_empty()).is_true()


func test_the_wheel_finds_the_nearest_place_with_a_stick() -> void:
	_port.read.shop.offer(["belt", "reader", "diverter", "lost_found"])
	_port.read.changed.emit(AirportReader.SHOP)
	_shell.wheel.open()
	for angle: float in range(0, 360, 15):
		var way: Vector2 = Vector2.UP.rotated(deg_to_rad(angle))
		for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
			event.axis = axis
			event.axis_value = way.x if axis == JOY_AXIS_LEFT_X else way.y
			_canvas.push_input(event)
		var place: int = _shell.wheel._place
		var is_there: bool = _port.read.shop.group_number(place + 1) != null
		assert_bool(is_there or place == ToolWheel.TOOLS_PLACE).is_true()


func test_at_night_the_key_for_trouble_leads_from_one_to_the_next_or_answers() -> void:
	var places: Array[Vector2i] = []
	var answers: Array[String] = []
	_port.stage.place_wanted.connect(func(cell: Vector2i) -> void: places.append(cell))
	_port.hand.answered.connect(func(words: String, _bad: bool) -> void: answers.append(words))
	_port.read.worries.list = []
	_port.read.worries.worst = null
	_shell.note.go_there()
	assert_array(answers).is_equal([tr("WORRY_NOWHERE")])
	for cell: Vector2i in [Vector2i(3, 4), Vector2i(8, 8)]:
		var worry: WorryNow = WorryNow.new()
		worry.cell = cell
		_port.read.worries.list.append(worry)
	_shell.note.go_there()
	_shell.note.go_there()
	assert_int(places.size()).is_equal(2)
	assert_bool(places[0] == places[1]).is_false()
