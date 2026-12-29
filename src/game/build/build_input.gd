class_name BuildInput
extends Node
## Turns mouse, keys and pad into moves of the camera and of the build tool. With a pad the
## middle of the screen is the pointer.

const DRAG_START: float = 6.0
const WHEEL_STEPS: float = 1.0
const PAD_ZOOM: float = 9.0
const MOUSE_TURN: float = 0.35

## So near the edge of the picture the mouse moves the camera.
const EDGE: float = 14.0

var enabled: bool = true

var _tool: BuildTool
var _view: AirportView
var _rig: CameraRig
var _pan_from: Vector3 = Vector3.INF
var _turning: bool = false
var _pressed_at: Vector2
var _moved: bool = false
var _is_mouse_there: bool = true


func set_up(tool: BuildTool, view: AirportView) -> void:
	_tool = tool
	_view = view
	_rig = view.rig


func _process(real_delta: float) -> void:
	if not enabled:
		return
	var delta: float = real_delta * Settings.data.play.camera_speed
	var way: Vector2 = Input.get_vector(
		&"camera_left", &"camera_right", &"camera_up", &"camera_down", 0.2
	)
	if way == Vector2.ZERO and Settings.data.play.edge_scroll:
		way = _way_of_edge()
	if way != Vector2.ZERO:
		_rig.pan(way, delta)
	var turn: float = Input.get_axis(&"turn_left", &"turn_right")
	if absf(turn) > 0.2:
		_rig.turn(turn, delta)
	var zoom: float = Input.get_axis(&"zoom_out", &"zoom_in")
	if absf(zoom) > 0.2:
		_rig.zoom(zoom * PAD_ZOOM * delta)
	_point()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_ENTER:
		_is_mouse_there = true
	elif what == NOTIFICATION_WM_MOUSE_EXIT:
		_is_mouse_there = false


## Where the mouse pushes the picture to.
func _way_of_edge() -> Vector2:
	if not _is_mouse_there or InputHints.device == InputGlyphs.Device.GAMEPAD:
		return Vector2.ZERO
	var at: Vector2 = InputHints.pointer
	var far: Vector2 = get_viewport().get_visible_rect().size - Vector2.ONE * EDGE
	return Vector2(
		float(at.x >= far.x) - float(at.x <= EDGE), float(at.y >= far.y) - float(at.y <= EDGE)
	)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouse:
		_mouse(event as InputEventMouse)
	elif event.is_action(&"ui_accept") and _is_answering():
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"build"):
		_rig.end_flight()
		_tool.press()
	elif event.is_action_released(&"build"):
		_tool.release()
	elif event.is_action_pressed(&"cancel_tool"):
		_tool.cancel()
	else:
		_shortcut(event)


## A button that has the focus was meant and has done its work. Godot lets the same press go on.
func _is_answering() -> bool:
	var focus: Control = get_viewport().gui_get_focus_owner()
	return focus != null and focus.is_visible_in_tree()


func _shortcut(event: InputEvent) -> void:
	if event.is_action_pressed(&"undo", true, true):
		_tool.undo()
	elif event.is_action_pressed(&"redo", true, true):
		_tool.redo()
	elif event.is_action_pressed(&"open_label") and _tool.mode == BuildTool.Mode.SELECT:
		_tool.open_with_key()
	elif event.is_action_pressed(&"rotate_part"):
		_tool.rotate()
	elif event.is_action_pressed(&"mirror_part"):
		_tool.flip()
	elif event.is_action_pressed(&"remove"):
		_tool.toggle_eraser()
	elif event.is_action_pressed(&"remove_here"):
		_tool.erase_here()
	elif event.is_action_pressed(&"copy_area"):
		_tool.take_copier()
	else:
		return
	get_viewport().set_input_as_handled()


func _mouse(event: InputEventMouse) -> void:
	if event is InputEventMouseMotion:
		_mouse_moved(event as InputEventMouseMotion)
		return
	var button: InputEventMouseButton = event
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_rig.zoom(WHEEL_STEPS, _rig.floor_point(button.position))
		MOUSE_BUTTON_WHEEL_DOWN:
			_rig.zoom(-WHEEL_STEPS)
		MOUSE_BUTTON_LEFT:
			_left(button)
		MOUSE_BUTTON_MIDDLE:
			_pan_from = _rig.floor_point(button.position) if button.pressed else Vector3.INF
		MOUSE_BUTTON_RIGHT:
			_right(button)


func _left(button: InputEventMouseButton) -> void:
	_point()
	if button.pressed:
		_rig.end_flight()
		_pressed_at = button.position
		_moved = false
	if _tool.mode == BuildTool.Mode.SELECT:
		# A click looks at a part, a drag moves the floor. When a panel is built anew under the mouse
		# its click ends here without having begun here: that one is not meant for the floor.
		var began_here: bool = _pan_from != Vector3.INF
		_pan_from = _rig.floor_point(button.position) if button.pressed else Vector3.INF
		if not button.pressed and began_here and not _moved:
			_look(button.position)
	elif Settings.data.click_to_drag:
		if button.pressed and _tool.is_dragging:
			_tool.release()
		elif button.pressed:
			_tool.press()
	elif button.pressed:
		_tool.press()
	else:
		_tool.release()


## A sign stands for the machine it speaks about. A warning never takes the click from another part
## beneath it.
func _sign_at(at: Vector2) -> FloatingSign:
	return _sign_under(_view.signs.sign_at(at), at)


func _sign_under(sign: FloatingSign, at: Vector2) -> FloatingSign:
	if sign != null and sign.is_alarm and not _view.airport.sim.part_at(_field_at(at)).is_empty():
		return null
	return sign


func _look(at: Vector2) -> void:
	var sign: FloatingSign = _sign_at(at)
	var hall: int = _view.halls.hall_at(at) if sign == null else -1
	if hall >= 0:
		# The plate stands for its opening, also where the ground below it is still for sale.
		_tool.point_at(_view.airport.source_cell(hall))
		_tool.press()
	elif sign == null:
		_tool.press()
	else:
		_tool.look_at_part(sign.stands_for)


## A short click cancels, holding and moving turns the camera.
func _right(button: InputEventMouseButton) -> void:
	if button.pressed:
		_pressed_at = button.position
		_moved = false
		_turning = true
	else:
		_turning = false
		if not _moved:
			_tool.cancel()


func _mouse_moved(motion: InputEventMouseMotion) -> void:
	# A quick hand goes over several fields within one frame. Each of them belongs to the belt.
	if _tool.is_dragging and InputHints.device == InputGlyphs.Device.KEYBOARD:
		_tool.point_at(_field_at(motion.position))
	if motion.position.distance_to(_pressed_at) > DRAG_START:
		_moved = true
	if _pan_from != Vector3.INF and _moved:
		_rig.drag(_pan_from, _rig.floor_point(motion.position))
	elif _turning and _moved:
		_rig.yaw = clampf(
			_rig.yaw - motion.relative.x * MOUSE_TURN, CameraRig.YAW_LEFT, CameraRig.YAW_RIGHT
		)


func _point() -> void:
	var viewport: Viewport = get_viewport()
	var at: Vector2 = viewport.get_visible_rect().size * 0.5
	if InputHints.device == InputGlyphs.Device.KEYBOARD:
		at = InputHints.pointer
	_view.keepers.rails.pointer = _rig.point_above(at, RailView.HEIGHT)
	Input.use_accumulated_input = not _tool.is_dragging
	_tool.read_sign(_sign_at(at) if _tool.mode == BuildTool.Mode.SELECT else null)
	_tool.point_at(_field_at(at))


func _field_at(screen: Vector2) -> Vector2i:
	var there: Vector3 = _rig.floor_point(screen)
	return Floors.on(_view.floor, Vector2i(floori(there.x), floori(there.z)))
