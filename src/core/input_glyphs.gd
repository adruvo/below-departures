class_name InputGlyphs
extends RefCounted
## Names of keys and buttons for hints, chosen by the device the player used last. PadGlyph draws
## the buttons of a pad.

enum Device { KEYBOARD, GAMEPAD }
## Pads whose buttons are called and marked differently.
enum Family { GENERIC, XBOX, PLAYSTATION, DECK }

## Parts of the names that pads tell the system, in small letters.
const FAMILY_NAMES: Dictionary[Family, Array] = {
	Family.DECK: ["steam deck", "steam virtual"],
	Family.PLAYSTATION: ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"],
	Family.XBOX: ["xbox", "xinput", "x-box"],
}
## Left bumper, right bumper, left trigger, right trigger.
const SHOULDERS: Dictionary[Family, Array] = {
	Family.GENERIC: ["L1", "R1", "L2", "R2"],
	Family.XBOX: ["LB", "RB", "LT", "RT"],
	Family.PLAYSTATION: ["L1", "R1", "L2", "R2"],
	Family.DECK: ["L1", "R1", "L2", "R2"],
}

const STICK_DEADZONE: float = 0.5
const PAD_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_DPAD_UP: "D-Up",
	JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left",
	JOY_BUTTON_DPAD_RIGHT: "D-Right",
	JOY_BUTTON_PADDLE1: "R4",
	JOY_BUTTON_PADDLE2: "L4",
	JOY_BUTTON_PADDLE3: "R5",
	JOY_BUTTON_PADDLE4: "L5",
}
## Keys whose name depends on the language.
const KEY_NAMES: Dictionary[Key, String] = {
	KEY_SPACE: "KEY_SPACE",
	KEY_ENTER: "KEY_ENTER",
	KEY_ESCAPE: "KEY_ESCAPE",
	KEY_TAB: "KEY_TAB",
	KEY_BACKSPACE: "KEY_BACKSPACE",
	KEY_DELETE: "KEY_DELETE",
	KEY_SHIFT: "KEY_SHIFT",
	KEY_UP: "KEY_UP",
	KEY_DOWN: "KEY_DOWN",
	KEY_LEFT: "KEY_LEFT",
	KEY_RIGHT: "KEY_RIGHT",
	KEY_COMMA: "KEY_COMMA",
	KEY_PERIOD: "KEY_PERIOD",
	KEY_PAGEUP: "KEY_PAGEUP",
	KEY_PAGEDOWN: "KEY_PAGEDOWN",
	KEY_HOME: "KEY_HOME",
	KEY_END: "KEY_END",
	KEY_INSERT: "KEY_INSERT",
}


## Device an event belongs to, or -1 when the event should not switch hints (mouse motion,
## stick noise).
static func device_for_event(event: InputEvent) -> int:
	if event is InputEventKey:
		return Device.KEYBOARD
	if event is InputEventJoypadButton:
		return Device.GAMEPAD
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		return Device.GAMEPAD if absf(motion.axis_value) >= STICK_DEADZONE else -1
	if event is InputEventMouseButton:
		return Device.KEYBOARD
	return -1


## Short label for one event, for example "Space", "A" or "LS Left".
static func event_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var key: InputEventKey = event
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		var text: String = _key_name(code)
		return "Ctrl+%s" % text if key.ctrl_pressed else text
	if event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event
		var fallback: String = TranslationServer.translate("KEY_BUTTON").format(
			{"number": button.button_index}
		)
		return PAD_BUTTONS.get(button.button_index, fallback)
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		var stick: String = "LS" if motion.axis <= JOY_AXIS_LEFT_Y else "RS"
		if motion.axis == JOY_AXIS_TRIGGER_LEFT:
			return "LT"
		if motion.axis == JOY_AXIS_TRIGGER_RIGHT:
			return "RT"
		var horizontal: bool = motion.axis == JOY_AXIS_LEFT_X or motion.axis == JOY_AXIS_RIGHT_X
		if horizontal:
			return stick + (" Left" if motion.axis_value < 0.0 else " Right")
		return stick + (" Up" if motion.axis_value < 0.0 else " Down")
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		return "Mouse %d" % mouse.button_index
	return ""


## What stands on the key here: letters by the keyboard that is plugged in, long names by language.
static func _key_name(code: Key) -> String:
	var label: Key = code
	if code >= KEY_A and code <= KEY_Z and DisplayServer.get_name() != "headless":
		label = DisplayServer.keyboard_get_label_from_physical(code)
		label = label if label >= KEY_A and label <= KEY_Z else code
	if not KEY_NAMES.has(label):
		return OS.get_keycode_string(label)
	return TranslationServer.translate(KEY_NAMES[label])


## Name of the first binding of an action that matches the device. Empty when nothing is bound.
static func action_text(action: StringName, device: int) -> String:
	return event_text(action_event(action, device))


## Null when nothing is bound.
static func action_event(action: StringName, device: int) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for event: InputEvent in InputMap.action_get_events(action):
		var is_pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
		if device == Device.GAMEPAD and is_pad:
			return event
		if device == Device.KEYBOARD and event is InputEventKey:
			return event
	return null


## Which pad this is, by the name it has in the system.
static func family_of(joy_name: String) -> Family:
	var name: String = joy_name.to_lower()
	for family: Family in FAMILY_NAMES:
		for part: String in FAMILY_NAMES[family]:
			if name.contains(part):
				return family
	return Family.GENERIC


## Whether PadGlyph can draw it. Paddles on the back have only a name.
static func has_picture(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion:
		return true
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	return button != null and button.button_index <= JOY_BUTTON_DPAD_RIGHT


static func is_shoulder(event: InputEvent) -> bool:
	return not shoulder_name(event, Family.GENERIC).is_empty()


## "" for everything that is no bumper and no trigger.
static func shoulder_name(event: InputEvent, family: Family) -> String:
	var place: int = -1
	if event is InputEventJoypadButton:
		var button: InputEventJoypadButton = event
		place = [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER].find(button.button_index)
	elif event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		place = [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT].find(motion.axis)
		place = place + 2 if place >= 0 else -1
	var names: Array = SHOULDERS[family]
	return str(names[place]) if place >= 0 else ""


static func stick_name(motion: InputEventJoypadMotion) -> String:
	return "L" if motion.axis <= JOY_AXIS_LEFT_Y else "R"


static func stick_way(motion: InputEventJoypadMotion) -> Vector2:
	var is_flat: bool = motion.axis == JOY_AXIS_LEFT_X or motion.axis == JOY_AXIS_RIGHT_X
	return (Vector2.RIGHT if is_flat else Vector2.DOWN) * signf(motion.axis_value)
