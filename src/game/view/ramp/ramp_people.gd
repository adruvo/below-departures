class_name RampPeople
extends Node3D
## Everybody who walks between the hall and the planes. The script says for each stand how far its
## line has come, the shader puts every one of them on the path and moves their legs.

const LOOKS: int = 6
## So many can be on the way at one stand at the same time.
const PLACES: int = 14
const MOST_STANDS: int = 24

var _material: ShaderMaterial = Materials.fresh("ramp_people")
## Per stand: column, how far the line is, how many they are, 1 while they arrive.
var _lines: PackedVector4Array = PackedVector4Array()
## Foot and deck of the stairs; door, its height, and how much they walk.
var _stairs: PackedVector4Array = PackedVector4Array()
var _doors: PackedVector4Array = PackedVector4Array()
var _stir: PackedFloat32Array = PackedFloat32Array()


func set_up(stands: int, width: float) -> void:
	_lines.resize(MOST_STANDS)
	_stairs.resize(MOST_STANDS)
	_doors.resize(MOST_STANDS)
	_stir.resize(MOST_STANDS)
	_material.set_shader_parameter("hall_door", GatePath.DOOR_OF_HALL)
	_material.set_shader_parameter("bend", GatePath.BEND)
	_material.set_shader_parameter("gap", Boarding.GAP)
	_material.set_shader_parameter("places", float(PLACES))
	_material.set_shader_parameter("level", RampPlaces.LEVEL)
	for look: int in LOOKS:
		var people: MultiMesh = MultiMesh.new()
		people.transform_format = MultiMesh.TRANSFORM_3D
		people.use_custom_data = true
		people.mesh = ModelLibrary.building("passenger_%d" % look)
		var places: Array[Color] = []
		for stand: int in stands:
			for place: int in PLACES:
				if (stand * 5 + place * 7 + place / 3) % LOOKS == look:
					places.append(Color(stand, place, fposmod(stand * 0.37 + place * 0.61, 1.0)))
		people.instance_count = places.size()
		for index: int in places.size():
			people.set_instance_transform(index, Transform3D.IDENTITY)
			people.set_instance_custom_data(index, places[index])
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = people
		node.material_override = _material
		node.custom_aabb = AABB(
			Vector3(-3.0, RampPlaces.LEVEL, -10.0), Vector3(width + 6.0, 4.0, 10.0)
		)
		add_child(node)


## `walks` says whether the line is under way; legs come to rest softly.
func show_line(
	stand: int, boarding: Boarding, path: GatePath, now: float, walks: bool, seconds: float
) -> void:
	_stir[stand] = move_toward(_stir[stand], 1.0 if walks else 0.0, seconds * 5.0)
	var arrives: bool = boarding.is_arriving(now)
	var far: float = boarding.arrived(now) if arrives else boarding.front
	var many: float = Boarding.ARRIVING if arrives else boarding.people
	_lines[stand] = Vector4(boarding.course.column, far, many, 1.0 if arrives else 0.0)
	_stairs[stand] = Vector4(path.foot.x, path.foot.y, path.deck.x, path.deck.y)
	_doors[stand] = Vector4(path.door.x, path.door.y, path.height, _stir[stand])


func hide_line(stand: int) -> void:
	_lines[stand] = Vector4.ZERO


func send() -> void:
	_material.set_shader_parameter("queues", _lines)
	_material.set_shader_parameter("stair_ends", _stairs)
	_material.set_shader_parameter("plane_doors", _doors)
