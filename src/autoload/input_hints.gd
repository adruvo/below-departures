extends Node
## Tracks which input device the player used last so hints can show the right glyphs, and where
## the mouse was last seen.

var device: int = InputGlyphs.Device.KEYBOARD
## The pad that was used last.
var family: InputGlyphs.Family = InputGlyphs.Family.GENERIC
var pad: int = 0
## Position of the mouse on the canvas, from its last event. Scripted input has no other one.
var pointer: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = (event as InputEventMouse).position
	var seen: int = InputGlyphs.device_for_event(event)
	if seen == InputGlyphs.Device.GAMEPAD:
		pad = event.device
		set_device(seen, InputGlyphs.family_of(_name_of_pad(event.device)))
	elif seen >= 0:
		set_device(seen)


func set_device(new_device: int, new_family: InputGlyphs.Family = family) -> void:
	if new_device == device and new_family == family:
		return
	device = new_device
	family = new_family
	Events.input_device_changed.emit(device)


## Steam hides the pads behind one of its own. On a Steam Deck that is the Deck itself.
func _name_of_pad(pad: int) -> String:
	return "steam deck" if OS.get_environment("SteamDeck") == "1" else Input.get_joy_name(pad)


## Glyph text for an action on the current device, for example "Enter" or "A".
func glyph(action: StringName) -> String:
	return InputGlyphs.action_text(action, device)
