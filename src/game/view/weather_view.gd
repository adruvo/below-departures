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

## What the wind drives over the ground: sheets above each other, `heights` over the concrete.
const DRIFTS: Dictionary[String, Dictionary] = {
	"mist":
	{
		"heights": [0.25, 0.7, 1.25, 1.9],
		"cover": 0.5,
		"dense": 0.35,
		"patches": Vector2(12.0, 6.5),
		"wind": Vector2(0.55, 0.12),
		"soft": 1.1,
		"color_day": Color("eef1f0"),
		"color_dusk": Color("ffd080"),
		"color_night": Color("5a6a80"),
	},
	"sand":
	{
		"heights": [0.12, 0.45, 1.0],
		"cover": 0.5,
		"dense": 0.5,
		"patches": Vector2(9.0, 2.4),
		"wind": Vector2(4.6, 0.5),
		"soft": 0.5,
		"color_day": Color("dcb67a"),
		"color_dusk": Color("e89a58"),
		"color_night": Color("5d6482"),
	},
}
## So far the sheets go on over the country around the airport.
const RUNOUT: float = 26.0
## Kinds of weather with air that trembles in the sun, this high over the concrete.
const HOT: PackedStringArray = ["sand"]
const HAZE_HEIGHT: float = 2.4
const MIST_FIELDS: float = 7.0
const MIST_SIZE: float = 9.0
const MIST_SECONDS: float = 16.0
const MIST_COLOR: Color = Color(0.86, 0.89, 0.92, 0.34)

var _flakes: Array[GPUParticles3D] = []
var _mist: GPUParticles3D
var _drifts: Array[ShaderMaterial] = []
var _haze: MeshInstance3D


## `west` and `north` are how far the ground upstairs reaches from the corner of the pit.
func set_up(kind: String, size: Vector2, west: float, north: float) -> void:
	var apron: Rect2 = Rect2(-west, -north, size.x + west, north - 0.6).grow(-1.2)
	_mist = _drifting(apron)
	if KINDS.has(kind):
		_flakes.append(_falling(KINDS[kind], apron))
	if DRIFTS.has(kind):
		_lay_drifts(DRIFTS[kind], apron.grow_individual(RUNOUT, RUNOUT, RUNOUT, 0.0))
	if HOT.has(kind):
		var air: ShaderMaterial = Materials.fresh("heat_haze")
		air.set_shader_parameter("field_size", apron.size)
		# It shows the picture behind it again, so whatever drifts has to come after it.
		air.render_priority = -1
		_haze = _sheet(apron, HAZE_HEIGHT, air)


## Clouds of fog creep over the apron.
func show_mist(is_foggy: bool) -> void:
	_mist.emitting = is_foggy


## `day` is 1 at noon and 0 at night, `dusk` is 1 while the sun is low.
func show_day(day: float, dusk: float) -> void:
	for drift: ShaderMaterial in _drifts:
		drift.set_shader_parameter("dusk", dusk)
	if _haze != null:
		var heat: float = day * (1.0 - dusk)
		_haze.visible = heat > 0.05
		(_haze.material_override as ShaderMaterial).set_shader_parameter("heat", heat)


## The weather stands still with the airport.
func move(pace: float) -> void:
	for flakes: GPUParticles3D in _flakes:
		flakes.speed_scale = minf(pace, 2.0)
	_mist.speed_scale = clampf(pace, 0.0, 2.0)


func _lay_drifts(kind: Dictionary, area: Rect2) -> void:
	var heights: Array = kind["heights"]
	for height: float in heights:
		var drift: ShaderMaterial = Materials.fresh("ground_drift")
		for key: String in kind:
			if key != "heights":
				drift.set_shader_parameter(key, kind[key])
		drift.set_shader_parameter("field_size", area.size)
		drift.set_shader_parameter("runout", RUNOUT)
		_sheet(area, height, drift)
		_drifts.append(drift)


## A flat sheet over an area of the ground upstairs.
func _sheet(area: Rect2, height: float, material: ShaderMaterial) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = area.size
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = plane
	sheet.material_override = material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle: Vector2 = area.get_center()
	sheet.position = Vector3(middle.x, DayLight.LEVEL + height, middle.y)
	add_child(sheet)
	return sheet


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
