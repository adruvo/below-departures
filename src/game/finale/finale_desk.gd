class_name FinaleDesk
extends GameModule
## The last evening: plays the scene of the last bag over the running airport. The player keeps the
## machine and the camera, and may free a bag that is stuck. The night waits until the last word.

const MUSIC: StringName = &"everybody_home"
## The violin from the shelf, when it went back to its owner.
const VIOLIN: StringName = &"everybody_home_violin"
const VIOLIN_IS_HOME: String = "violin_home"
const NOBODY: Vector2i = Vector2i(-1, -1)
## After so many seconds on one field the last bag is stuck, and the tools come back to help it.
const STUCK: float = 12.0

var _script: FinaleScript
var _lines: FinaleLines
var _guests: Array[FinaleGuests.Guest] = []
var _bag: Vector2i = NOBODY
var _is_following: bool = false
var _followed: Vector3 = Vector3.INF
## What comes when the scene is over.
var _afterwards: Callable = Callable()
var _is_possible: bool = false
var _is_quiet: bool = false
var _still: float = 0.0


func join(new_game: Game) -> void:
	super(new_game)
	_is_possible = game.airport.id == Catalog.airports()[-1] and Session.is_story()
	if not _is_possible:
		return
	_guests = FinaleGuests.of(FinaleGuests.remembered(game.airport))
	_script = FinaleScript.new(_guests)
	_script.scene_changed.connect(_on_scene_changed)
	_script.guest_spoke.connect(game.view.glass.light)
	_lines = FinaleLines.create()
	_lines.follow_pressed.connect(look_at_bag)
	_script.line_changed.connect(_lines.say)
	game.layer.add_child(_lines)


func advance(delta: float) -> void:
	if not _is_possible or game.is_closing:
		return
	var farewell: Dictionary = game.airport.sim.farewell()
	var seconds: float = game.view.pace.airport_seconds(delta)
	_script.advance(farewell, _end_known(), seconds)
	if not _script.is_running():
		return
	var at: Variant = farewell.get("at")
	var before: Vector2i = _bag
	_bag = Fields.cell({"cell": at}) if at != null else NOBODY
	_still = _still + seconds if _bag == before and _bag != NOBODY else 0.0
	_hush(_still < STUCK)
	if _bag != NOBODY:
		game.view.glass.follow(Vector2(_bag) + Vector2(0.5, 0.5))
	_lines.show_bag(_bag != NOBODY)
	_follow_bag()


## Calls `what` once the scene is over, or at once.
func after(what: Callable) -> void:
	if _is_possible and _script.is_running():
		_afterwards = what
	else:
		what.call()


func scene() -> FinaleScript.Scene:
	return _script.scene if _is_possible else FinaleScript.Scene.NONE


func is_running() -> bool:
	return _is_possible and _script.is_running()


## The camera goes along with the last bag, until the player moves it.
func look_at_bag() -> bool:
	if not is_running() or _bag == NOBODY:
		return false
	_is_following = true
	game.fly_to(_bag)
	_followed = game.view.rig.target
	return true


func _follow_bag() -> void:
	if not _is_following or _bag == NOBODY:
		return
	var rig: CameraRig = game.view.rig
	if not rig.target.is_equal_approx(_followed):
		_is_following = false
		return
	rig.target = Vector3(_bag.x + 0.5, rig.target.y, _bag.y + 0.5)
	_followed = rig.target


## The hall belongs to the last bag alone, as long as it finds its way.
func _hush(is_quiet: bool) -> void:
	if is_quiet == _is_quiet:
		return
	_is_quiet = is_quiet
	game.ui().hush(is_quiet)
	for pins: Node3D in [game.view.signs.jams, game.view.signs.faults]:
		pins.visible = not is_quiet


func _on_scene_changed(scene: FinaleScript.Scene) -> void:
	var view: AirportView = game.view
	match scene:
		FinaleScript.Scene.LIGHTS:
			view.pace.level = 0
			view.glass.dim()
			if Session.is_career():
				Career.keep_ending(game.airport)
			Audio.play(&"time_stops")
		FinaleScript.Scene.GLASS:
			view.glass.turn_on(_place_of_hall(), _place_of_gate(), _guests)
			var voices: Array[StringName] = []
			if FinaleGuests.remembered(game.airport).has(VIOLIN_IS_HOME):
				voices.append(VIOLIN)
			Audio.music.perform(MUSIC, true, voices)
		FinaleScript.Scene.END:
			if _script.end == "home":
				view.joy.wave_off(_flight().gate, _flight().index)
		FinaleScript.Scene.OVER:
			_lines.hide()
			_hush(false)
			if _afterwards.is_valid():
				_afterwards.call()
			elif game.airport.is_day():
				view.run_ahead()


func _flight() -> FlightNow:
	return game.reader.board.flight_of(Fields.whole(game.airport.sim.farewell(), "flight"))


func _place_of_hall() -> Vector2:
	return Vector2(game.airport.source_cell(_flight().hall))


func _place_of_gate() -> Vector2:
	return Vector2(game.airport.chute_cell(_flight().gate))


func _end_known() -> String:
	return Career.end_of_last_bag(game.airport)
