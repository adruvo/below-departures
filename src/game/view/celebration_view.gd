class_name CelebrationView
extends ViewLayer
## Joy in the world: paper over a gate whose plane left with every bag, and fireworks over the
## apron when an airport reaches its goal. The camera never moves for it.

const POPS: int = 4
const PAPERS: int = 26
const PAPER_SECONDS: float = 2.0
## Seconds between two gates that are happy. Planes that leave together share one.
const APART: float = 12.0
const GATE_AT: Vector3 = Vector3(0.5, DayLight.LEVEL + 0.4, -0.6)
const ROCKETS: int = 5
const SPARKS: int = 140
const SPARK_SECONDS: float = 1.9
const SHOW_SECONDS: float = 9.0
const ROCKET_EVERY: float = 0.4
## Height of the fireworks, and how deep into the picture: from its upper edge to its lower one.
## Things up there are seen farther north than they are.
const SKY: float = DayLight.LEVEL + 3.0
const DEPTH: Vector2 = Vector2(0.38, 0.72)
## How much is left of all this for players who want less motion.
const CALM_SHARE: float = 0.25

var _airport: Airport
var _rig: CameraRig
var _pops: Array[GPUParticles3D] = []
var _rockets: Array[GPUParticles3D] = []
var _next_pop: int = 0
var _next_rocket: int = 0
var _show_left: float = 0.0
var _until_rocket: float = 0.0
var _until_pop: float = 0.0


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	_rig = stage.rig
	for index: int in POPS:
		_pops.append(_add(_paper(), PAPERS, PAPER_SECONDS, Vector2(0.2, 0.13), 1.0))
	for index: int in ROCKETS:
		_rockets.append(_add(_sparks(), SPARKS, SPARK_SECONDS, Vector2(0.15, 0.15), 1.7))


func handle(event: Dictionary) -> void:
	if event["type"] != "plane_left":
		return
	for flight: Dictionary in _airport.sim.flights():
		if flight["id"] == event["flight"] and is_full(flight):
			wave_off(Fields.whole(event, "stand"), Fields.whole(flight, "id"))


## Bags that still wait in a hall are not lost yet, but they are not on board either.
static func is_full(flight: Dictionary) -> bool:
	var loaded: int = Fields.whole(flight, "loaded")
	return loaded > 0 and loaded >= Fields.whole(flight, "planned")


## A plane left and nothing of it stayed behind. A joy that comes every few seconds is litter, so
## there is time between two of them.
func wave_off(stand: int, flight: int) -> void:
	if _until_pop > 0.0:
		return
	_until_pop = APART
	_pop(stand, flight)


func _pop(stand: int, flight: int) -> void:
	var gate: Vector2i = _airport.chute_cell(stand)
	_fire(_pops[_next_pop], Vector3(gate.x, 0.0, gate.y) + GATE_AT, _airport.flight_color(flight))
	_next_pop = (_next_pop + 1) % POPS


## The airport has reached its goal.
func show_goal() -> void:
	_show_left = SHOW_SECONDS
	_until_rocket = 0.0
	for stand: int in _airport.stand_count():
		_pop(stand, stand % _airport.flight_defs.size())


## Nothing in the air any more, as after a jump in time.
func clear() -> void:
	_show_left = 0.0
	for burst: GPUParticles3D in _pops + _rockets:
		burst.restart()
		burst.emitting = false


func is_showing() -> bool:
	return _show_left > 0.0


## In real seconds: the show goes on while the airport sleeps. The fireworks come to the camera, the
## camera does not go to them.
func move(moment: ViewMoment) -> void:
	_until_pop = maxf(_until_pop - moment.delta, 0.0)
	if _show_left <= 0.0:
		return
	_show_left -= moment.delta
	_until_rocket -= moment.delta
	if _until_rocket > 0.0:
		return
	_until_rocket = ROCKET_EVERY / (CALM_SHARE if Juice.reduced_motion else 1.0)
	var window: Rect2 = _rig.window()
	var flight: int = randi() % _airport.flight_defs.size()
	var side: float = randf_range(0.15, 0.85)
	var across: float = window.position.x + window.size.x * side
	var deep: float = window.position.y + window.size.y * randf_range(DEPTH.x, DEPTH.y)
	var at: Vector3 = Vector3(across, SKY + randf_range(-1.0, 2.0), deep)
	_fire(_rockets[_next_rocket], at, _airport.flight_color(flight))
	_next_rocket = (_next_rocket + 1) % ROCKETS
	Audio.play(&"firework", Vector2(side * 2.0 - 1.0, 0.0))


func _fire(burst: GPUParticles3D, at: Vector3, color: Color) -> void:
	burst.position = at
	var course: ParticleProcessMaterial = burst.process_material
	var colors: Gradient = Gradient.new()
	colors.set_color(0, color)
	colors.set_color(1, color.lerp(Color.WHITE, 0.35))
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = colors
	course.color_initial_ramp = ramp
	burst.amount_ratio = CALM_SHARE if Juice.reduced_motion else 1.0
	burst.restart()


func _add(
	course: ParticleProcessMaterial, amount: int, seconds: float, piece: Vector2, glow: float
) -> GPUParticles3D:
	var burst: GPUParticles3D = GPUParticles3D.new()
	burst.amount = amount
	burst.lifetime = seconds
	burst.one_shot = true
	burst.emitting = false
	burst.explosiveness = 0.95
	burst.process_material = course
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.visibility_aabb = AABB(Vector3(-9.0, -9.0, -9.0), Vector3(18.0, 18.0, 18.0))
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = piece
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(glow, glow, glow)
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	mesh.material = paint
	burst.draw_pass_1 = mesh
	add_child(burst)
	return burst


static func _paper() -> ParticleProcessMaterial:
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.direction = Vector3(0.0, 1.0, 0.25)
	course.spread = 32.0
	course.initial_velocity_min = 4.5
	course.initial_velocity_max = 9.0
	course.gravity = Vector3(0.0, -4.5, 0.0)
	course.damping_min = 1.5
	course.damping_max = 3.0
	course.angle_max = 360.0
	course.angular_velocity_min = -320.0
	course.angular_velocity_max = 320.0
	course.scale_curve = SoftPuff.fading([Vector2(0.0, 1.0), Vector2(0.8, 1.0), Vector2(1.0, 0.0)])
	return course


static func _sparks() -> ParticleProcessMaterial:
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.direction = Vector3.UP
	course.spread = 180.0
	course.initial_velocity_min = 5.0
	course.initial_velocity_max = 7.5
	course.gravity = Vector3(0.0, -2.4, 0.0)
	course.damping_min = 2.5
	course.damping_max = 3.5
	course.scale_curve = SoftPuff.fading([Vector2(0.0, 1.0), Vector2(0.55, 0.8), Vector2(1.0, 0.0)])
	return course
