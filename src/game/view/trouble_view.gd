class_name TroubleView
extends ViewLayer
## Makes the trouble of the day visible where it is: a sign at the gate that moved, smoke over a
## tired motor, pickets in front of the desks. Fog and football teams are up to the light and the
## crowd.

const PICKETS: int = 6
const PICKET_LOOKS: int = 3
const PICKET_AWAY: float = 1.75
const PICKET_GAP: float = 0.8
const PICKET_BEAT: float = 5.0
const SIGN_HEIGHT: float = 2.7
const SMOKE_HEIGHT: float = 0.62
const ICON_HEIGHT: float = 0.9
const ICON_SIZE: float = 1.1
const READING_DISTANCE: float = 32.0

var _airport: Airport
var _gate_sign: Node3D = Node3D.new()
var _smoke: GPUParticles3D
var _icon: Sprite3D = Sprite3D.new()
var _pickets: Array[MultiMesh] = []
var _picket_hall: Node3D = Node3D.new()
var _cell: Vector2i
var _time: float = 0.0


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	add_child(_gate_sign)
	add_child(_picket_hall)
	for look: int in PICKET_LOOKS:
		var places: Array[Transform3D] = []
		places.resize(int(PICKETS / float(PICKET_LOOKS)))
		_pickets.append(Prop.many(_picket_hall, "picket_%d" % look, places))
	_smoke = _new_smoke()
	add_child(_smoke)
	_icon.texture = Ui.icon("warning")
	_icon.pixel_size = ICON_SIZE / _icon.texture.get_height()
	# It stands on its foot, so that it points at the belt from everywhere.
	_icon.offset.y = _icon.texture.get_height() * 0.5
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.no_depth_test = true
	_icon.shaded = false
	add_child(_icon)
	rebuild()


## Reads again what is wrong. Called when the day or the machine changed.
func rebuild() -> void:
	var trouble: Dictionary = _airport.sim.trouble()
	for old: Node in _gate_sign.get_children():
		old.queue_free()
	if trouble.get("what") == "gate_change":
		_hang_gate_sign(trouble)
	var failing: Dictionary = _airport.sim.failing()
	_smoke.emitting = not failing.is_empty()
	_smoke.visible = not failing.is_empty()
	_icon.visible = not failing.is_empty()
	if not failing.is_empty():
		_cell = Fields.cell(failing)
		_smoke.position = Floors.spot(_cell, SMOKE_HEIGHT)
	_picket_hall.visible = is_on_strike(_airport)


func handle(event: Dictionary) -> void:
	if event["type"] == "trouble":
		rebuild()


## Smoke on the floor that is not on show is only told by the sign.
func move(moment: ViewMoment) -> void:
	_time += moment.seconds
	_smoke.speed_scale = clampf(moment.tempo, 0.0, 2.0)
	if _icon.visible:
		var far: float = maxf(1.0, moment.distance / READING_DISTANCE)
		_icon.scale = Vector3.ONE * far
		_icon.position = Floors.spot(_cell, ICON_HEIGHT + 0.12 * sin(_time * 3.0))
		_smoke.visible = Floors.of(_cell) == moment.floor
	if _picket_hall.visible:
		_walk_pickets()


## Whether nobody works at the desks right now.
static func is_on_strike(airport: Airport) -> bool:
	var trouble: Dictionary = airport.sim.trouble()
	if trouble.get("what") != "strike" or not airport.is_day():
		return false
	var now: float = airport.now() * Airport.TICKS_PER_SECOND
	return now >= Fields.number(trouble, "from") and now < Fields.number(trouble, "until")


func _walk_pickets() -> void:
	var hall: int = Fields.whole(_airport.sim.trouble(), "hall")
	var out: Vector2 = _airport.outwards(hall)
	var opening: Vector2 = Vector2(Floors.flat(_airport.source_cell(hall))) + Vector2(0.5, 0.5)
	var level: float = DayLight.LEVEL if out == Vector2.LEFT else 0.0
	for index: int in PICKETS:
		var beat: float = _time * PICKET_BEAT + index * 1.7
		var away: float = PICKET_AWAY + (index % 2) * 0.5
		var along: float = (index - (PICKETS - 1) * 0.5) * PICKET_GAP
		var spot: Vector2 = opening + out * (0.5 + away) + out.orthogonal() * along
		var at: Vector3 = Vector3(spot.x, level + absf(sin(beat)) * 0.09, spot.y)
		var place: Transform3D = Prop.turned(at, rad_to_deg(-out.angle()) + 14.0 * sin(beat * 0.5))
		_pickets[index % PICKET_LOOKS].set_instance_transform(
			int(index / float(PICKET_LOOKS)), place
		)


## Hangs over the gate where the plane does not stand: its flight, an arrow, the new number.
func _hang_gate_sign(trouble: Dictionary) -> void:
	var flight: int = Fields.whole(trouble, "flight")
	var code: String = str(_airport.flight_defs[flight]["code"])
	var gate: int = Fields.whole(trouble, "to") + 1
	var cell: Vector2i = _airport.chute_cell(Fields.whole(trouble, "from"))
	var board: MeshInstance3D = Prop.single(
		_gate_sign, "gate_notice", Vector3(cell.x + 0.5, SIGN_HEIGHT, cell.y + 0.9)
	)
	Prop.paint(board, _airport.flight_color(flight))
	var words: Label3D = Prop.text(
		board, "%s > %d" % [code, gate], Vector3(0.0, 0.0, 0.07), 0.5, Palette.TEXT
	)
	words.outline_size = 24
	words.outline_modulate = Color(0.05, 0.04, 0.03)


static func _new_smoke() -> GPUParticles3D:
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	course.emission_sphere_radius = 0.18
	course.direction = Vector3.UP
	course.spread = 14.0
	course.gravity = Vector3(0.12, 0.25, 0.0)
	course.initial_velocity_min = 0.9
	course.initial_velocity_max = 1.4
	course.scale_min = 0.7
	course.scale_max = 1.3
	course.scale_curve = SoftPuff.fading([Vector2(0.0, 0.35), Vector2(1.0, 1.9)])
	course.alpha_curve = SoftPuff.fading([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
	var smoke: GPUParticles3D = GPUParticles3D.new()
	smoke.amount = 60
	smoke.lifetime = 3.6
	smoke.preprocess = smoke.lifetime
	smoke.process_material = course
	smoke.draw_pass_1 = SoftPuff.mesh(1.5, Color(0.3, 0.3, 0.33))
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return smoke
