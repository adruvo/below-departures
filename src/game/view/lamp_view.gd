class_name LampView
extends Node3D
## The lamps over the pit: they hang from the roof that the picture leaves out, throw warm pools on
## the floor, and their light stands in the dusty air at night.

const EVERY: float = 8.0
const HEIGHT: float = 3.5
## What is left of a lamp over land for sale.
const UNLIT: float = 0.12
const CONE_WIDTH: float = 3.1
## Nothing hangs between the player and the belts when the camera is down there.
const CLOSE_UP: float = 40.0
## From here a lamp is only a pale dot over the bags. Its light stays.
const FAR_AWAY: float = 56.0
## By day a lamp is one more white spot over the bags, so it comes into the picture at dusk.
const DUSK: float = 0.6
const DUST_PER_LAMP: int = 14
## What is left while the fuse is out: the lamps themselves, the light in the air, and its color.
const DARK_POOL: float = 0.12
const DARK_FILL: float = 0.3
const EMERGENCY: Color = Color(1.0, 0.32, 0.26)
const OUT: Color = Color(0.22, 0.2, 0.2)
## What is left of the lamps and of the light in the air on the last evening.
const DIM_POOL: float = 0.06
const DIM_FILL: float = 0.17

var _day: float = 0.0
var _size: Vector2
var _color: Color
## Strength at night and at noon of the light under a lamp and of what all lamps together leave
## in the air, see pit_light.gdshaderinc.
var _pool: Vector2
var _fill: Vector2
var _grid: Vector2i
var _places: Array[Vector3] = []
var _cones: MultiMesh
var _beams: MultiMeshInstance3D = MultiMeshInstance3D.new()
var _fittings: Node3D = Node3D.new()
## A lamp without light.
var _out: StandardMaterial3D = StandardMaterial3D.new()


## No lamp hangs over the yard in the open, `court`.
func set_up(size: Vector2i, court: Rect2, look: AirportLook) -> void:
	_color = look.color("lamp", "light")
	_pool = look.night_and_noon("pool", "light")
	_fill = look.night_and_noon("fill", "light")
	var across: int = maxi(roundi(size.x / EVERY), 1)
	var down: int = maxi(roundi(size.y / EVERY), 1)
	_size = size
	_grid = Vector2i(across, down)
	add_child(_fittings)
	_out.albedo_color = OUT
	var lamps: Array[Transform3D] = []
	for x: int in across:
		var column: float = (x + 0.5) * size.x / across
		for z: int in down:
			_places.append(Vector3(column, HEIGHT, (z + 0.5) * size.y / down))
			if not court.has_point(Vector2(column, _places[-1].z)):
				lamps.append(Prop.turned(_places[-1], 0.0))
	Prop.many(_fittings, look.word("lamp"), lamps)
	for node: GeometryInstance3D in _fittings.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_cones()
	_build_dust(size, _places.size())


func follow(distance: float) -> void:
	_fittings.visible = _day < DUSK and distance > CLOSE_UP and distance < FAR_AWAY


## `day` is 1 at noon and 0 at night. Without `power` only the emergency lamps are on. `dimmed` 1 is
## the last evening, when somebody turned them down.
func show_day(day: float, power: float = 1.0, dimmed: float = 0.0) -> void:
	var pool: float = lerpf(_pool.x, _pool.y, day) * lerpf(1.0, DIM_POOL, dimmed)
	var fill: float = lerpf(_fill.x, _fill.y, day) * lerpf(1.0, DIM_FILL, dimmed)
	_set_light(&"lamp_light", pool * lerpf(DARK_POOL, 1.0, power), power)
	_set_light(&"pit_light", fill * lerpf(DARK_FILL, 1.0, power), power)
	_day = day
	_beams.visible = power > 0.5 and dimmed < 0.5
	var is_lit: bool = power > 0.5 and dimmed < 0.5
	for node: GeometryInstance3D in _fittings.get_children():
		node.material_override = Materials.prop() if is_lit else _out


## Only the land of the player has power. `is_own` answers that for a field.
func light_land(is_own: Callable) -> void:
	var lamps: Image = Image.create_empty(_grid.x, _grid.y, false, Image.FORMAT_RF)
	for lamp: int in _places.size():
		var at: Vector3 = _places[lamp]
		var is_lit: bool = is_own.call(Vector2(at.x, at.z))
		var field: Vector2i = Vector2i(at.x * _grid.x / _size.x, at.z * _grid.y / _size.y)
		lamps.set_pixelv(field, Color(1.0 if is_lit else UNLIT, 0.0, 0.0))
		var size: Vector3 = Vector3.ONE * float(is_lit)
		var middle: Vector3 = Vector3(at.x, _cones.mesh.get_aabb().size.y * 0.5, at.z)
		_cones.set_instance_transform(lamp, Transform3D(Basis.from_scale(size), middle))
	RenderingServer.global_shader_parameter_set(&"pit_lamps", ImageTexture.create_from_image(lamps))


func _set_light(parameter: StringName, strength: float, power: float) -> void:
	var light: Color = EMERGENCY.lerp(_color, power).srgb_to_linear() * strength
	RenderingServer.global_shader_parameter_set(parameter, Vector3(light.r, light.g, light.b))


func _build_cones() -> void:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.3
	cone.bottom_radius = CONE_WIDTH
	cone.height = HEIGHT - 0.2
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 40
	cone.rings = 1
	var air: ShaderMaterial = Materials.fresh("light_cone")
	air.set_shader_parameter("lamp", _color)
	cone.material = air
	_cones = MultiMesh.new()
	_cones.transform_format = MultiMesh.TRANSFORM_3D
	_cones.mesh = cone
	_cones.instance_count = _places.size()
	_beams.multimesh = _cones
	_beams.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beams)


func _build_dust(size: Vector2i, lamps: int) -> void:
	var speck: QuadMesh = QuadMesh.new()
	speck.size = Vector2(0.035, 0.035)
	speck.material = Materials.fresh("dust")
	var course: ParticleProcessMaterial = ParticleProcessMaterial.new()
	course.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	course.emission_box_extents = Vector3(size.x * 0.5, HEIGHT * 0.45, size.y * 0.5)
	course.gravity = Vector3.ZERO
	course.initial_velocity_min = 0.02
	course.initial_velocity_max = 0.12
	course.spread = 180.0
	var dust: GPUParticles3D = GPUParticles3D.new()
	dust.amount = mini(lamps * DUST_PER_LAMP, 400)
	dust.lifetime = 14.0
	dust.preprocess = 14.0
	dust.process_material = course
	dust.draw_pass_1 = speck
	dust.position = Vector3(size.x * 0.5, HEIGHT * 0.5, size.y * 0.5)
	dust.visibility_aabb = AABB(-dust.position, Vector3(size.x, HEIGHT + 1.0, size.y))
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SoftPuff.thin_out(dust)
	add_child(dust)
