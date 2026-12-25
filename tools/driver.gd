extends Node
## Plays like a person: moves the mouse, clicks, drags, presses keys and pad buttons. Used by
## tools/autoplay.gd. Every step goes through Input.parse_input_event, never past the game.

const TAP: float = 0.05

var _at: Vector2 = Vector2(400.0, 400.0)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


## Waits until `condition` holds, at most `seconds`. Returns whether it did.
func until(condition: Callable, seconds: float) -> bool:
	var left: float = seconds
	while not condition.call():
		if left <= 0.0:
			return false
		await get_tree().process_frame
		left -= passed()
	return true


## Seconds of the last frame. With --fixed-fps they are shorter than on the clock on the wall,
## so a slow machine sees the same game.
func passed() -> float:
	return get_process_delta_time() / Engine.time_scale


func key(keycode: Key, ctrl: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.ctrl_pressed = ctrl
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait(TAP)


func pad(button: JoyButton, seconds: float = TAP) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait(seconds if pressed else TAP)


## Presses a trigger and lets it go.
func trigger(axis: JoyAxis) -> void:
	await stick(axis, 1.0)
	await stick(axis, 0.0)


func stick(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	await wait(TAP)


## Positions are in the canvas, as controls report them.
func move(to: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	var window: Vector2 = _in_window(to)
	event.position = window
	event.global_position = window
	event.relative = window - _in_window(_at)
	_at = to
	Input.parse_input_event(event)
	await frames(1)


func button(pressed: bool, index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	event.position = _in_window(_at)
	event.global_position = event.position
	Input.parse_input_event(event)
	await frames(1)


func click(at: Vector2) -> void:
	await move(at)
	await button(true)
	await button(false)


func press(control: Control) -> void:
	await click(control.get_global_rect().get_center())


func drag(path: PackedVector2Array) -> void:
	await move(path[0])
	await button(true)
	for index: int in range(1, path.size()):
		await move(path[index])
	await button(false)


func wheel(steps: int) -> void:
	for step: int in absi(steps):
		await button(true, MOUSE_BUTTON_WHEEL_UP if steps > 0 else MOUSE_BUTTON_WHEEL_DOWN)
		await button(false, MOUSE_BUTTON_WHEEL_UP if steps > 0 else MOUSE_BUTTON_WHEEL_DOWN)


func _in_window(at: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * at
