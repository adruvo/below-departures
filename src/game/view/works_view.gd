class_name WorksView
extends Node3D
## The landmarks that money buys, see `works` in content/looks. Each is built once and stands for
## good. A new one rises out of the ground, those of a loaded game are simply there.

## A work stands now. These are its things, for whoever has to make room.
signal built(things: Array)

const RISE_SECONDS: float = 1.1
## A lamp over a thing with `glow`: how high above its top, and how far its light goes beyond that.
const GLOW_ABOVE: float = 1.2
const GLOW_REACH: float = 5.0

var _airport: Airport
var _look: AirportLook
var _shown: Dictionary[String, SceneryView] = {}
## A lamp and its strength at night.
var _glows: Dictionary[OmniLight3D, float] = {}
var _night: float = 0.0


func set_up(airport: Airport, look: AirportLook) -> void:
	_airport = airport
	_look = look
	for id: String in look.works():
		if airport.sim.has_work(id):
			show_work(id, false)


## Builds what was bought since the last time.
func refresh() -> void:
	for id: String in _look.works():
		if _airport.sim.has_work(id):
			show_work(id, true)


func is_shown(id: String) -> bool:
	return _shown.has(id) and _shown[id].visible


func show_work(id: String, is_new: bool) -> void:
	if _shown.has(id):
		return
	var things: Array = _look.work(id)
	var width: float = _airport.size.x
	var view: SceneryView = SceneryView.of(things, width)
	_shown[id] = view
	add_child(view)
	for thing: Dictionary in things:
		if thing.has("glow"):
			_hang_lamp(view, thing, width)
	built.emit(things)
	if not is_new or Juice.reduced_motion:
		_hide_former(things)
		return
	var rise: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	view.position.y = -view.height
	(
		rise
		. tween_property(view, "position:y", 0.0, RISE_SECONDS)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	rise.tween_callback(_hide_former.bind(things))


## `seconds` that passed in the airport.
func move(seconds: float) -> void:
	for id: String in _shown:
		_shown[id].move(seconds)


## `day` is 1 at noon and 0 at night.
func show_day(day: float) -> void:
	if _night == 1.0 - day:
		return
	_night = 1.0 - day
	for lamp: OmniLight3D in _glows:
		_light(lamp)


## The next stage of a building stands where the one before was.
func _hide_former(things: Array) -> void:
	for thing: Dictionary in things:
		if thing.has("instead_of"):
			_shown[str(thing["instead_of"])].visible = false


func _hang_lamp(view: SceneryView, thing: Dictionary, width: float) -> void:
	var at: Vector2 = AirportLook.place_of(thing, width)
	var up: float = GLOW_ABOVE + SceneryView.height_of(thing)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = _look.color("lamp", "light")
	lamp.omni_range = up + GLOW_REACH
	lamp.position = Vector3(at.x, SceneryView.level_of(thing) + up, at.y)
	view.add_child(lamp)
	_glows[lamp] = Fields.number(thing, "glow")
	_light(lamp)


func _light(lamp: OmniLight3D) -> void:
	lamp.light_energy = _glows[lamp] * _night
	lamp.visible = _night > 0.02
