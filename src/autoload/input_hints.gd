extends Node
## Tracks which input device the player used last so hints can show the right glyphs, and where
## the mouse was last seen.

var device: int = InputGlyphs.Device.KEYBOARD
## Position of the mouse on the canvas, from its last event. Scripted input has no other one.
var pointer: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = (event as InputEventMouse).position
	var seen: int = InputGlyphs.device_for_event(event)
	if seen >= 0:
		set_device(seen)


func set_device(new_device: int) -> void:
	if new_device == device:
		return
	device = new_device
	Events.input_device_changed.emit(device)


## Glyph text for an action on the current device, for example "Enter" or "A".
func glyph(action: StringName) -> String:
	return InputGlyphs.action_text(action, device)
