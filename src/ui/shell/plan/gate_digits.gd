class_name GateDigits
extends RefCounted
## Gate numbers from the keys. Where there are ten gates or more, a first digit waits a moment for
## the second one.

const WAIT: float = 0.7
const NONE: int = -1

## What was typed and may go on, 0 when nothing was.
var _begun: int = 0
var _left: float = 0.0


static func digit_of(event: InputEvent) -> int:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.is_command_or_control_pressed():
		return NONE
	var code: Key = key.physical_keycode if key.keycode == KEY_NONE else key.keycode
	if code >= KEY_0 and code <= KEY_9:
		return code - KEY_0
	# Top row of keyboards that write letters with accents there.
	if key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
		return key.physical_keycode - KEY_0
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return code - KEY_KP_0
	return NONE


func is_waiting() -> bool:
	return _begun > 0


func text() -> String:
	return str(_begun) if _begun > 0 else ""


func forget() -> void:
	_begun = 0


## The gate that is meant, from 0, NONE while it is not clear yet.
func type(digit: int, gates: int) -> int:
	var number: int = _begun * 10 + digit
	if number > gates:
		number = digit
	_begun = 0
	if number == 0 or number > gates:
		return NONE
	if number * 10 <= gates:
		_begun = number
		_left = WAIT
		return NONE
	return number - 1


## The gate that a single digit meant after all.
func advance(delta: float) -> int:
	if _begun == 0:
		return NONE
	_left -= delta
	if _left > 0.0:
		return NONE
	var gate: int = _begun - 1
	_begun = 0
	return gate
