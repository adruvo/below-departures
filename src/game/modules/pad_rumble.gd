class_name PadRumble
extends GameModule
## What the hands feel on a pad: a part that sits, one that does not, and a plane that left without
## all of its bags. Weak and short, never while something only runs.

## How strong the light and the heavy motor are, and for how long.
const SITS: Vector3 = Vector3(0.25, 0.0, 0.05)
const GONE: Vector3 = Vector3(0.15, 0.1, 0.06)
const REFUSED: Vector3 = Vector3(0.0, 0.35, 0.12)
const LEFT_BEHIND: Vector3 = Vector3(0.1, 0.45, 0.22)

## The last one, for tests: no pad says what it was told.
var last: Vector3 = Vector3.ZERO


func join(new_game: Game) -> void:
	super(new_game)
	var tool: BuildTool = game.tool
	tool.built.connect(func(_parts: Array, _money: int) -> void: _feel(SITS))
	tool.removed.connect(func(_count: int, _money: int) -> void: _feel(GONE))
	tool.refused.connect(func(_problem: String) -> void: _feel(REFUSED))
	game.airport.happened.connect(_on_event)


func _on_event(event: Dictionary) -> void:
	if str(event["type"]) != "plane_left":
		return
	for flight: Dictionary in game.airport.sim.flights():
		if flight["id"] == event["flight"] and Fields.whole(flight, "lost") > 0:
			_feel(LEFT_BEHIND)


func _feel(how: Vector3) -> void:
	if not Settings.data.play.vibration or InputHints.device != InputGlyphs.Device.GAMEPAD:
		return
	last = how
	Input.start_joy_vibration(InputHints.pad, how.x, how.y, how.z)
