class_name LampView
extends Node3D
## The lamps over the pit: they hang on wires between the north wall and thin masts at the open
## side, throw warm pools on the floor, and their light stands in the dusty air at night.

const EVERY: float = 8.0
const HEIGHT: float = 3.5
## What is left of a lamp over land for sale.
const UNLIT: float = 0.12
const CONE_WIDTH: float = 3.1
## Nothing hangs between the player and the belts when the camera is down there.
const CLOSE_UP: float = 40.0
## From here a lamp is smaller than a pixel. Its light stays.
const FAR_AWAY: float = 200.0
const DUST_PER_LAMP: int = 14

var _size: Vector2
var _color: Color
## Strength at night and at noon of the light under a lamp and of what all lamps together leave
## in the air, see pit_light.gdshaderinc.
var _pool: Vector2
var _fill: Vector2
var _grid: Vector2i
var _places: Array[Vector3] = []
var _cones: MultiMesh
## Lamps, wires and masts.
var _fittings: Node3D = Node3D.new()


func set_up(size: Vector2i, look: AirportLook) -> void:
	_color = look.color("lamp", "light")
	_pool = look.night_and_noon("pool", "light")
	_fill = look.night_and_noon("fill", "light")
	var across: int = maxi(roundi(size.x / EVERY), 1)
	var down: int = maxi(roundi(size.y / EVERY), 1)
	_size = size
	_grid = Vector2i(across, down)
	add_child(_fittings)
	var lamps: Array[Transform3D] = []
	var wires: Array[Transform3D] = []
	var masts: Array[Transform3D] = []
	var level: float = HEIGHT + 1.6
	var flat: Basis = Basis(Vector3.RIGHT, PI * 0.5)
	for x: int in across:
		var column: float = (x + 0.5) * size.x / across
		wires.append(Transform3D(flat, Vector3(column, level, size.y * 0.5)))
		masts.append(Prop.turned(Vector3(column, level * 0.5, size.y - 0.12), 0.0))
		for z: int in down:
			_places.append(Vector3(column, HEIGHT, (z + 0.5) * size.y / down))
			lamps.append(Prop.turned(_places[-1], 0.0))
	Prop.many(_fittings, look.word("lamp"), lamps)
	_many_rods(wires, size.y, 0.014)
	_many_rods(masts, level, 0.045)
	for node: GeometryInstance3D in _fittings.get_children():
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_cones()
	_build_dust(size, _places.size())


func follow(distance: float) -> void:
	_fittings.visible = distance > CLOSE_UP and distance < FAR_AWAY


## `day` is 1 at noon and 0 at night.
func show_day(day: float) -> void:
	_set_light(&"lamp_light", lerpf(_pool.x, _pool.y, day))
	_set_light(&"pit_light", lerpf(_fill.x, _fill.y, day))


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


func _set_light(parameter: StringName, strength: float) -> void:
	var light: Color = _color.srgb_to_linear() * strength
	RenderingServer.global_shader_parameter_set(parameter, Vector3(light.r, light.g, light.b))


func _many_rods(places: Array[Transform3D], length: float, radius: float) -> void:
	var steel: StandardMaterial3D = StandardMaterial3D.new()
	steel.albedo_color = Color(0.05, 0.055, 0.06)
	steel.roughness = 0.5
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = radius
	rod.bottom_radius = radius
	rod.height = length
	rod.radial_segments = 8
	rod.rings = 1
	var rods: MultiMesh = MultiMesh.new()
	rods.transform_format = MultiMesh.TRANSFORM_3D
	rods.mesh = rod
	rods.instance_count = places.size()
	for index: int in places.size():
		rods.set_instance_transform(index, places[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = rods
	node.material_override = steel
	_fittings.add_child(node)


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
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _cones
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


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
	add_child(dust)
