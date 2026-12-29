class_name FinaleDesk
extends GameModule
## The last evening: plays the scene of the last bag over the running airport. The picture goes
## along with the bag until the player moves it. Nothing else lies over it, only a bag that is stuck
## brings the tools back. The night waits until the last word.

const MUSIC: StringName = &"everybody_home"
## The violin from the shelf, when it went back to its owner.
const VIOLIN: StringName = &"everybody_home_violin"
const VIOLIN_IS_HOME: String = "violin_home"
const NOBODY: Vector2i = Vector2i(-1, -1)
## After so many seconds on one field the last bag is stuck, and the tools come back to help it.
const STUCK: float = 12.0
## How fast the picture goes along.
const GLIDE: float = 1.8
## From how far away it is seen: while the lights go down, on the ride, and at the plane.
const WIDE: float = 52.0
const CLOSE: float = 16.0
const PLANE: float = 33.0
const TO_THE_PLANE: Vector2 = Vector2(0.0, -5.0)
const AT_ITS_NOSE: Vector2 = Vector2(0.5, -5.0)
## So many seconds before the ride the picture goes down to where it begins.
const DIVE: float = 3.0
const ZOOM: float = 0.7
## Time passes no slower than this in the airport, and no faster while the bag is awaited.
const SLOWEST: float = 0.16
const FASTEST: float = 2.0

var _script: FinaleScript
var _lines: FinaleLines
var _way: FinaleWay
var _guests: Array[FinaleGuests.Guest] = []
var _bag: Vector2i = NOBODY
## The picture goes along with the bag, until the player moves it.
var _is_following: bool = true
var _followed: Vector3 = Vector3.INF
var _away: float = WIDE
var _seen_from: float = WIDE
var _place: Vector2 = Vector2.INF
## What comes when the scene is over.
var _afterwards: Callable = Callable()
var _is_possible: bool = false
var _is_quiet: bool = false
var _still: float = 0.0
## When the lights went down, by the clock of the airport.
var _begin: float = 0.0


func join(new_game: Game) -> void:
	super(new_game)
	_is_possible = game.airport.id == Catalog.airports()[-1] and Session.is_story()
	if not _is_possible:
		return
	game.view.glass.prepare()
	_guests = FinaleGuests.of(FinaleGuests.remembered(game.airport))
	_script = FinaleScript.new(_guests)
	_script.scene_changed.connect(_on_scene_changed)
	_script.guest_spoke.connect(game.view.glass.light)
	_lines = FinaleLines.create()
	_lines.follow_pressed.connect(look_at_bag)
	_lines.skip_pressed.connect(_script.skip)
	_script.line_changed.connect(_lines.say)
	game.layer.add_child(_lines)


func advance(delta: float) -> void:
	if not _is_possible or game.is_closing:
		return
	var farewell: Dictionary = game.airport.sim.farewell()
	var pace: Pace = game.view.pace
	# What is said keeps its own time, however slowly the belts run meanwhile.
	var seconds: float = 0.0 if pace.paused else delta * float(pace.speed())
	_script.advance(farewell, _end_known(), seconds)
	if not _script.is_running():
		return
	if game.airport.is_day() and _script.scene == FinaleScript.Scene.LIGHTS:
		_way.look_ahead()
	elif _script.scene == FinaleScript.Scene.GLASS and _script.seconds_to_ride() < DIVE:
		_place = _way.fields[0]
		_away = CLOSE
	var at: Variant = farewell.get("at")
	var before: Vector2i = _bag
	_bag = Fields.cell({"cell": at}) if at != null else NOBODY
	_still = _still + pace.airport_seconds(delta) if _bag == before and _bag != NOBODY else 0.0
	_hush(_still < STUCK)
	if _bag != NOBODY and _script.scene < FinaleScript.Scene.END:
		_place = Vector2(_bag) + Vector2(0.5, 0.5)
		game.view.glass.follow(_place)
	_script.passed = game.view.glass.passed()
	pace.tempo = _tempo()
	if _script.is_skipping and _script.end.is_empty() and game.airport.is_day():
		pace.is_running_ahead = true
	_lines.offer(not _is_following, _script.scene < FinaleScript.Scene.END)
	_go_along(delta)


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


func is_following() -> bool:
	return _is_following


## The key for it: back to the last bag, and whoever is there already goes past the rest.
func look_at_bag() -> bool:
	if not is_running():
		return false
	if _is_following:
		_script.skip()
	else:
		_is_following = true
		_followed = game.view.rig.target
	return true


## So slow that everybody along the way has their say while the bag goes by, and before that so that
## it comes when the glass is on.
func _tempo() -> float:
	if _script.is_skipping or _script.scene >= FinaleScript.Scene.END:
		return 1.0
	if _way.takes == 0.0:
		return 1.0
	var gone: float = game.airport.now() - _begin
	if _script.scene < FinaleScript.Scene.RIDE:
		var left: float = _way.comes_in - gone
		return clampf(left / maxf(_script.seconds_to_ride() + 1.0, 1.0), SLOWEST, FASTEST)
	if _bag == NOBODY:
		return 1.0
	var rest: float = _way.comes_in + _way.takes - gone
	return clampf(rest / maxf(_script.seconds_of_ride(), 1.0), SLOWEST, 1.0)


func _go_along(delta: float) -> void:
	if not _is_following or _place == Vector2.INF:
		return
	var rig: CameraRig = game.view.rig
	if _followed == Vector3.INF:
		_followed = rig.target
	# The wheel brings the picture closer and moves it a little. Only who moves it on purpose leaves.
	var is_zoomed: bool = not is_equal_approx(rig.distance, _seen_from)
	if not rig.target.is_equal_approx(_followed) and not is_zoomed:
		_is_following = false
		return
	if is_zoomed:
		_away = rig.distance
	var there: Vector3 = Vector3(_place.x, rig.target.y, _place.y)
	rig.target = rig.target.lerp(there, 1.0 - exp(-GLIDE * delta))
	rig.distance = lerpf(rig.distance, _away, 1.0 - exp(-ZOOM * delta))
	_seen_from = rig.distance
	_followed = rig.target


## The hall belongs to the last bag alone, as long as it finds its way.
func _hush(is_quiet: bool) -> void:
	if is_quiet == _is_quiet:
		return
	_is_quiet = is_quiet
	game.ui().hush(is_quiet)
	for layer: ViewLayer in [game.view.signs, game.view.flight_marks]:
		layer.visible = not is_quiet
	game.view.halls.is_wanted = not is_quiet


func _on_scene_changed(scene: FinaleScript.Scene) -> void:
	var view: AirportView = game.view
	match scene:
		FinaleScript.Scene.LIGHTS:
			view.pace.level = 0
			view.glass.dim(_guests)
			Audio.announcer.is_held = true
			_way = FinaleWay.new(game.airport.sim)
			_begin = game.airport.now()
			_place = _place_of_hall().lerp(_place_of_gate(), 0.5)
			_away = WIDE
			_seen_from = view.rig.distance
			view.rig.yaw = AirportView.START_YAW
			if Session.is_career():
				Career.keep_ending(game.airport)
			Audio.play(&"time_stops")
		FinaleScript.Scene.GLASS:
			_way.settle(_place_of_hall(), _place_of_gate())
			view.glass.turn_on(_way, _guests, CLOSE, AirportView.START_YAW)
			var voices: Array[StringName] = []
			if FinaleGuests.remembered(game.airport).has(VIOLIN_IS_HOME):
				voices.append(VIOLIN)
			Audio.music.perform(MUSIC, true, voices)
		FinaleScript.Scene.END:
			view.pace.is_running_ahead = false
			if _script.end == "home":
				_away = PLANE
				_place = _place_of_gate() + TO_THE_PLANE
				view.glass.lift_light(_place_of_gate() + AT_ITS_NOSE)
				view.joy.wave_off(_flight().gate, _flight().index)
		FinaleScript.Scene.OVER:
			_lines.hide()
			view.pace.tempo = 1.0
			_hush(false)
			Audio.announcer.is_held = false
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
