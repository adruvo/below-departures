class_name WorksView
extends ViewLayer
## The landmarks that money buys, see `works` in content/looks. Each is built once and stands for
## good. A new one rises out of the ground, those of a loaded game are simply there.

const RISE_SECONDS: float = 1.1
## A lamp over a thing with `glow`: how high above its top, and how far its light goes beyond that.
const GLOW_ABOVE: float = 1.2
const GLOW_REACH: float = 5.0

var _stage: ViewStage
var _airport: Airport
var _look: AirportLook
var _shown: Dictionary[String, SceneryView] = {}
var _model: SceneryView
## A lamp and its strength at night.
var _glows: Dictionary[OmniLight3D, float] = {}
var _night: float = 0.0


func set_up(stage: ViewStage) -> void:
	_stage = stage
	_airport = stage.airport
	_look = stage.look
	for id: String in _look.works():
		if _airport.sim.has_work(id):
			show_work(id, false)


## Builds what was bought since the last time.
func refresh_books() -> void:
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
	_stage.landmark_built.emit(things)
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


## A work that is not paid yet, see-through, in its place. "" takes it away. Says where it is.
func show_model(id: String) -> Vector2:
	if _model != null:
		_model.queue_free()
		_model = null
	if id.is_empty() or _shown.has(id):
		return Vector2.INF
	var things: Array = _look.work(id)
	_model = SceneryView.of(things, _airport.size.x)
	add_child(_model)
	var glass: ShaderMaterial = Materials.fresh("ghost")
	glass.set_shader_parameter("tint", GhostView.FITS)
	for node: Node in _model.find_children("*", "GeometryInstance3D", true, false):
		var shape: GeometryInstance3D = node
		shape.material_override = glass
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var thing: Dictionary = things[0]
	return AirportLook.place_of(thing, _airport.size.x)


func move(moment: ViewMoment) -> void:
	for id: String in _shown:
		_shown[id].move(moment.seconds)
	if _night == 1.0 - moment.day:
		return
	_night = 1.0 - moment.day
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
