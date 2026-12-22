class_name LampView
extends Node3D
## The lamps over the pit: they hang on wires between the north wall and thin masts at the open
## side, throw warm pools on the floor, and their light stands in the dusty air at night.

const EVERY: float = 8.0
const HEIGHT: float = 3.5
const COLOR: Color = Color(1.0, 0.76, 0.48)
const SPOT_ENERGY: Vector2 = Vector2(5.5, 14.0)
const FILL_ENERGY: Vector2 = Vector2(0.7, 0.8)
## What is left of a lamp over land for sale.
const UNLIT: float = 0.12
const CONE_WIDTH: float = 3.1
const CLOSE_UP: float = 24.0
const DUST_PER_LAMP: int = 14

var _day: float = 1.0
## Per lamp: whether it hangs over land of the player.
var _lit: PackedByteArray = PackedByteArray()
var _cones: MultiMesh
var _spots: Array[SpotLight3D] = []
var _fills: Array[OmniLight3D] = []


func set_up(size: Vector2i) -> void:
	var across: int = maxi(roundi(size.x / EVERY), 1)
	var down: int = maxi(roundi(size.y / EVERY), 1)
	var places: Array[Transform3D] = []
	for x: int in across:
		var column: float = (x + 0.5) * size.x / across
		_hang_wire(column, size.y)
		for z: int in down:
			var at: Vector3 = Vector3(column, HEIGHT, (z + 0.5) * size.y / down)
			places.append(Prop.turned(at, 0.0))
			_light(at)
	for place: Transform3D in places:
		_leave_close_ups(Prop.single(self, "hanging_lamp", place.origin))
	_build_cones(places)
	_build_dust(size, places.size())


## `day` is 1 at noon and 0 at night.
func show_day(day: float) -> void:
	_day = day
	for lamp: int in _spots.size():
		var share: float = 1.0 if _lit[lamp] == 1 else UNLIT
		_spots[lamp].light_energy = lerpf(SPOT_ENERGY.y, SPOT_ENERGY.x, day) * share
		_fills[lamp].light_energy = lerpf(FILL_ENERGY.y, FILL_ENERGY.x, day) * share


## Only the land of the player has power. `is_own` answers that for a field.
func light_land(is_own: Callable) -> void:
	for lamp: int in _spots.size():
		var at: Vector3 = _spots[lamp].position
		_lit[lamp] = 1 if is_own.call(Vector2(at.x, at.z)) else 0
		var size: Vector3 = Vector3.ONE * float(_lit[lamp])
		var middle: Vector3 = Vector3(at.x, _cones.mesh.get_aabb().size.y * 0.5, at.z)
		_cones.set_instance_transform(lamp, Transform3D(Basis.from_scale(size), middle))
	show_day(_day)


func _light(at: Vector3) -> void:
	var spot: SpotLight3D = SpotLight3D.new()
	spot.light_color = COLOR
	spot.spot_range = 8.5
	spot.spot_angle = 58.0
	spot.spot_angle_attenuation = 0.8
	spot.spot_attenuation = 0.8
	spot.position = at - Vector3(0.0, 0.1, 0.0)
	spot.rotation_degrees.x = -90.0
	add_child(spot)
	_spots.append(spot)
	_lit.append(1)
	var fill: OmniLight3D = OmniLight3D.new()
	fill.light_color = COLOR
	fill.omni_range = EVERY * 1.2
	fill.position = at + Vector3(0.0, 0.7, 0.0)
	add_child(fill)
	_fills.append(fill)


func _hang_wire(x: float, length: float) -> void:
	var steel: StandardMaterial3D = StandardMaterial3D.new()
	steel.albedo_color = Color(0.05, 0.055, 0.06)
	steel.roughness = 0.5
	var level: float = HEIGHT + 1.6
	_rod(Vector3(x, level, length * 0.5), Vector3(90.0, 0.0, 0.0), length, 0.014, steel)
	_rod(Vector3(x, level * 0.5, length - 0.12), Vector3.ZERO, level, 0.045, steel)


func _rod(at: Vector3, turn: Vector3, length: float, radius: float, paint: Material) -> void:
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = radius
	rod.bottom_radius = radius
	rod.height = length
	rod.radial_segments = 8
	rod.rings = 1
	rod.material = paint
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = rod
	node.position = at
	node.rotation_degrees = turn
	add_child(node)
	_leave_close_ups(node)


## Nothing hangs between the player and the belts when the camera is down there.
func _leave_close_ups(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_begin = CLOSE_UP
	node.visibility_range_begin_margin = 1.0


func _build_cones(places: Array[Transform3D]) -> void:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.3
	cone.bottom_radius = CONE_WIDTH
	cone.height = HEIGHT - 0.2
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 40
	cone.rings = 1
	cone.material = Materials.fresh("light_cone")
	_cones = MultiMesh.new()
	_cones.transform_format = MultiMesh.TRANSFORM_3D
	_cones.mesh = cone
	_cones.instance_count = places.size()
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
