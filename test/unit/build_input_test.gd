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
	assert_int(_tool._trail.size()).is_equal(1)
	_button(false)
	assert_bool(rig.is_at_rest()).is_true()


func test_a_flight_that_the_player_steers_goes_on_under_a_click() -> void:
	var rig: CameraRig = _input._rig
	rig.cut()
	rig.zoom(3.0)
	var wanted: float = rig.distance
	_button(true)
	assert_float(rig.distance).is_equal(wanted)
