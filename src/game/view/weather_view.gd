class_name WeatherView
extends Node3D
## What falls from the sky, only outside: the pit has a roof that the picture leaves out.

const ABOVE: float = 11.0
## Height, size of a flake or drop, how many per field, speed and spread sideways.
const KINDS: Dictionary[String, Dictionary] = {
	"snow":
	{
		"size": Vector2(0.14, 0.14),
		"per_field": 2.6,
		"speed": 1.25,
		"drift": 0.25,
		"color": Color(1.0, 1.0, 1.0, 0.9)
	},
	"rain":
	{
		"size": Vector2(0.018, 0.62),
		"per_field": 0.9,
		"speed": 15.0,
		"drift": 0.4,
		"color": Color(0.75, 0.84, 0.9, 0.34)
	},
}

const MIST_FIELDS: float = 7.0
const MIST_SIZE: float = 9.0
const MIST_SECONDS: float = 16.0
const MIST_COLOR: Color = Color(0.86, 0.89, 0.92, 0.34)

var _flakes: Array[GPUParticles3D] = []
var _mist: GPUParticles3D


## `west` and `north` are how far the ground upstairs reaches from the corner of the pit.
func set_up(kind: String, size: Vector2, west: float, north: float) -> void:
	var apron: Rect2 = Rect2(-west, -north, size.x + west, north - 0.6).grow(-1.2)
	_mist = _drifting(apron)
	if KINDS.has(kind):
		_flakes.append(_falling(KINDS[kind], apron))


## Clouds of fog creep over the apron.
func show_mist(is_foggy: bool) -> void:
	_mist.emitting = is_foggy


## The weather stands still with the airport.
func move(pace: float) -> void:
	for flakes: GPUParticles3D in _flakes:
		flakes.speed_scale = minf(pace, 2.0)
	_mist.speed_scale = clampf(pace, 0.0, 2.0)


func _drifting(area: Rect2) -> GPUParticles3D:
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	course.emission_box_extents = Vector3(area.size.x * 0.5, 0.5, area.size.y * 0.42)
	course.direction = Vector3.RIGHT
	course.spread = 8.0
	course.gravity = Vector3.ZERO
	course.initial_velocity_min = 0.3
	course.initial_velocity_max = 0.8
	course.scale_min = 0.7
	course.scale_max = 1.4
	course.alpha_curve = SoftPuff.come_and_go()
	var mist: GPUParticles3D = GPUParticles3D.new()
	mist.amount = maxi(int(area.get_area() / MIST_FIELDS), 1)
	mist.lifetime = MIST_SECONDS
	mist.preprocess = MIST_SECONDS
	mist.process_material = course
	mist.draw_pass_1 = SoftPuff.mesh(MIST_SIZE, MIST_COLOR)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.emitting = false
	var middle: Vector2 = area.get_center()
	mist.position = Vector3(middle.x, DayLight.LEVEL + 2.0, middle.y)
	mist.visibility_aabb = AABB(
		Vector3(-area.size.x * 0.6, -6.0, -area.size.y * 0.6),
		Vector3(area.size.x * 1.2, 12.0, area.size.y * 1.2)
	)
	add_child(mist)
	return mist


func _falling(kind: Dictionary, area: Rect2) -> GPUParticles3D:
	var speed: float = Fields.number(kind, "speed")
	var drift: float = Fields.number(kind, "drift")
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	course.emission_box_extents = Vector3(area.size.x * 0.5, 0.2, area.size.y * 0.5)
	course.direction = Vector3(drift * 0.4, -speed, 0.0).normalized()
	course.spread = 6.0 + 8.0 * drift / speed
	course.gravity = Vector3.ZERO
	course.initial_velocity_min = speed * 0.8
	course.initial_velocity_max = speed * 1.2
	var flake: QuadMesh = QuadMesh.new()
	flake.size = kind["size"]
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	paint.albedo_color = kind["color"]
	flake.material = paint
	var flakes: GPUParticles3D = GPUParticles3D.new()
	flakes.amount = int(area.get_area() * Fields.number(kind, "per_field"))
	flakes.lifetime = ABOVE / speed
	flakes.preprocess = flakes.lifetime
	flakes.process_material = course
	flakes.draw_pass_1 = flake
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle: Vector2 = area.get_center()
	flakes.position = Vector3(middle.x, DayLight.LEVEL + ABOVE, middle.y)
	flakes.visibility_aabb = AABB(
		Vector3(-area.size.x * 0.5, -ABOVE, -area.size.y * 0.5),
		Vector3(area.size.x, ABOVE, area.size.y)
	)
	add_child(flakes)
	return flakes
