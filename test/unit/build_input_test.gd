extends GdUnitTestSuite

const VIEW: PackedScene = preload("res://src/game/view/airport_view.tscn")

var _airport: Airport
var _tool: BuildTool
var _input: BuildInput
var _looks: int = 0


func before_test() -> void:
	_airport = Airport.open("old_harbour", 1)
	var view: AirportView = VIEW.instantiate()
	add_child(view)
	auto_free(view)
	view.set_up(_airport)
	_tool = auto_free(BuildTool.new(_airport))
	_input = BuildInput.new()
	view.add_child(_input)
	_input.set_up(_tool, view)
	_looks = 0
	_tool.selected.connect(func(_part: Dictionary) -> void: _looks += 1)


func _button(pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = Vector2(200.0, 200.0)
	_input._unhandled_input(event)


func test_a_click_on_the_floor_looks_at_it() -> void:
	_button(true)
	assert_int(_looks).is_equal(0)
	_button(false)
	assert_int(_looks).is_equal(1)


## The triangle over a mistake floats above other machines. Those still take their own clicks.
func test_a_warning_does_not_take_the_click_of_the_part_below() -> void:
	var at: Vector2 = _spot_on_free_ground()
	assert_vector(at).is_not_equal(Vector2.INF)
	var mark: FloatingSign = FaultView.Mark.new(Vector2i(1, 1))
	assert_bool(mark.is_alarm).is_true()
	mark.free()
	assert_object(_input._sign_under(_sign(true), at)).is_not_null()
	var field: Vector2i = _input._field_at(at)
	assert_str(_airport.order({"do": "edit", "place": [_belt(field)]})).is_empty()
	assert_object(_input._sign_under(_sign(true), at)).is_null()
	assert_object(_input._sign_under(_sign(false), at)).is_not_null()


func _sign(is_alarm: bool) -> FloatingSign:
	var sign: FloatingSign = auto_free(FloatingSign.new())
	sign.is_alarm = is_alarm
	return sign


func _spot_on_free_ground() -> Vector2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	for y: int in range(20, int(size.y), 40):
		for x: int in range(20, int(size.x), 40):
			var belt: Dictionary = _belt(_input._field_at(Vector2(x, y)))
			if _airport.sim.check({"do": "edit", "place": [belt]}).is_empty():
				return Vector2(x, y)
	return Vector2.INF


func _belt(cell: Vector2i) -> Dictionary:
	return {"kind": "belt", "cell": [cell.x, cell.y], "dir": "east"}


## A panel that is built anew by its own button lets the end of that click through to the floor.
func test_the_end_of_a_click_on_a_panel_is_not_meant_for_the_floor() -> void:
	_button(false)
	assert_int(_looks).is_equal(0)
	_button(true)
	_button(false)
	_button(false)
	assert_int(_looks).is_equal(1)


func test_the_mouse_at_the_edge_moves_the_camera_when_it_is_wanted() -> void:
	InputHints.pointer = Vector2(2.0, 300.0)
	assert_vector(_input._way_of_edge()).is_equal(Vector2.LEFT)
	InputHints.pointer = Vector2(300.0, 300.0)
	assert_vector(_input._way_of_edge()).is_equal(Vector2.ZERO)
	InputHints.pointer = Vector2(2.0, 300.0)
	_input.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	assert_vector(_input._way_of_edge()).is_equal(Vector2.ZERO)


## The picture flies to the place of a tip while the hand draws a belt already.
func test_the_floor_does_not_slip_away_under_a_hand_that_builds() -> void:
	var rig: CameraRig = _input._rig
	rig.cut()
	_tool.take_part("belt")
	InputHints.pointer = Vector2(200.0, 200.0)
	rig.look_at_cell(Vector2(4.0, 4.0), 26.0, 20.0)
	for frame: int in 3:
		rig._process(0.016)
	assert_bool(rig.is_at_rest()).is_false()
	_input._point()
	var meant: Vector2i = _tool.cell
	_button(true)
	for frame: int in 60:
		rig._process(0.016)
		_input._point()
	assert_vector(_tool.cell).is_equal(meant)
	assert_int(_tool._belt.trail.size()).is_equal(1)
	_button(false)
	assert_bool(rig.is_at_rest()).is_true()


func test_a_flight_that_the_player_steers_goes_on_under_a_click() -> void:
	var rig: CameraRig = _input._rig
	rig.cut()
	rig.zoom(3.0)
	var wanted: float = rig.distance
	_button(true)
	assert_float(rig.distance).is_equal(wanted)


## A U and a staircase, by a quick mouse and by moving the picture under the middle, as a pad does.
func test_a_drawn_belt_keeps_its_path_by_mouse_and_by_pad() -> void:
	var shapes: Array = [
		[Vector2i(8, 12), Vector2i(8, 16), Vector2i(10, 16), Vector2i(10, 12)],
		[Vector2i(8, 12), Vector2i(12, 12), Vector2i(12, 14), Vector2i(9, 14), Vector2i(9, 17)],
	]
	var rig: CameraRig = _input._rig
	for shape: Array in shapes:
		var path: Array[Vector2i] = [shape[0]]
		for corner: Vector2i in shape.slice(1):
			while path[-1] != corner:
				path.append(path[-1] + (corner - path[-1]).sign())
		for is_pad: bool in [false, true]:
			InputHints.device = (
				InputGlyphs.Device.GAMEPAD if is_pad else InputGlyphs.Device.KEYBOARD
			)
			rig.look_at_cell(Vector2(10.0, 14.0), 24.0, 0.0)
			rig.cut()
			_tool.take_part("belt")
			_tool.point_at(path[0])
			_tool.press()
			for cell: Vector2i in path.slice(1):
				if is_pad:
					rig.look_at_cell(Vector2(cell) + Vector2(0.5, 0.5), 24.0, 0.0)
					rig.cut()
					_input._point()
				else:
					var motion: InputEventMouseMotion = InputEventMouseMotion.new()
					motion.position = rig.camera.unproject_position(Floors.spot(cell, 0.1))
					_input._unhandled_input(motion)
			assert_array(_tool.plan.map(Fields.cell)).is_equal(path)
			_tool.put_away()
	InputHints.device = InputGlyphs.Device.KEYBOARD
	Input.use_accumulated_input = true
