class_name StandsView
extends Node3D
## What stands at the gates upstairs: chute door, loader, booth, stairs, blocks, cones, the man with
## the two lights. Stairs, blocks and cones follow the plane, everything else is always there.

const DOOR_OPEN: float = 1.55
const DOOR_REST: float = 0.38
const DOOR_SPEED: float = 1.4
## A fence around a gate to come: along its line, and down both sides.
const FENCE_LINE: float = -5.2
const FENCE: PackedFloat32Array = [-2.0, 0.0, 2.0]
## Always there once the gate is built.
const GEAR: Dictionary[String, Vector4] = {
	"loader": Vector4(-1.5, -5.0, RampPlaces.LOADER_TURN, 1.0),
	"loadmaster": Vector4(-2.3, -4.6, 20.0, 1.0),
	"ramp/power_unit": Vector4(-1.75, -2.5, 55.0, 1.0),
	"ramp/booth": Vector4(1.55, -2.3, 0.0, 1.0),
}
## Seconds after a plane stands until the stairs are there, and before the push back that they go.
const STAIRS_COME: Vector2 = Vector2(0.5, 1.7)
const STAIRS_GO: Vector2 = Vector2(1.9, 0.7)
const BLOCKS_AFTER: float = 0.8
## The number painted on the ground, read from far away.
const NUMBER_SIZE: float = 1.2
const BLOCKS_BEFORE: float = 0.9
## The marshaller comes out this long before the plane, and goes when it stands.
const MARSHAL_FROM: float = 7.0
const MARSHAL_SPEED: float = 1.3
const MARSHAL_HOME: Vector2 = Vector2(1.0, -2.75)

var _doors: Array[MeshInstance3D] = []
var _gear: Array[Node3D] = []
var _fences: Array[Node3D] = []
var _stairs: MultiMesh
var _blocks: MultiMesh
var _cones: MultiMesh
var _marshallers: MultiMesh
## What is on show per stand, so that nothing is set again that did not change.
var _shown: PackedFloat32Array = PackedFloat32Array()
## 1 where the man with the lights is out.
var _marshals: PackedByteArray = PackedByteArray()


func set_up(airport: Airport) -> void:
	var stands: int = airport.stand_count()
	for stand: int in stands:
		_build(stand, airport.chute_cell(stand), airport.size.x)
	_stairs = _hidden("stairs", stands)
	_blocks = _hidden("ramp/blocks", stands)
	_cones = _hidden("cone", stands * RampPlaces.CONES.size())
	_marshallers = _hidden("ramp/marshaller", stands)
	_shown.resize(stands)
	_shown.fill(-1.0)
	_marshals.resize(stands)


## A gate that nobody has paid for yet is a place behind a fence.
func show_built(built: PackedByteArray) -> void:
	for stand: int in built.size():
		_gear[stand].visible = built[stand] == 1
		_fences[stand].visible = built[stand] == 0


func move_door(stand: int, is_open: bool, seconds: float) -> void:
	var goal: float = DOOR_REST + (DOOR_OPEN if is_open else 0.0)
	var height: float = _doors[stand].position.y
	if height != goal:
		_doors[stand].position.y = move_toward(height, goal, seconds * DOOR_SPEED)


## Where the stairs, the blocks and the cones are for the plane that is there now or comes next.
func serve(stand: int, course: PlaneCourse, path: GatePath, now: float) -> void:
	_marshal(stand, course, now)
	var since: float = now - course.parked_from()
	var left: float = course.push - now
	var docked: float = (
		smoothstep(STAIRS_COME.x, STAIRS_COME.y, since) * smoothstep(STAIRS_GO.y, STAIRS_GO.x, left)
	)
	var blocked: float = (
		smoothstep(0.0, BLOCKS_AFTER, since) * smoothstep(0.0, BLOCKS_BEFORE, left - 0.3)
	)
	var shown: float = docked + blocked * 4.0 + 1.0
	if is_equal_approx(shown, _shown[stand]):
		return
	_shown[stand] = shown
	_stairs.set_instance_transform(stand, path.stairs(course.column, docked))
	var small: Basis = Basis.from_scale(Vector3.ONE * maxf(blocked, 0.001))
	var here: Vector3 = Vector3(course.column, 0.0, 0.0)
	_blocks.set_instance_transform(stand, Transform3D(small, here + RampPlaces.WHEEL_BLOCKS))
	for cone: int in RampPlaces.CONES.size():
		_cones.set_instance_transform(
			stand * RampPlaces.CONES.size() + cone,
			Transform3D(small, here + RampPlaces.CONES[cone])
		)


func clear() -> void:
	_shown.fill(-1.0)
	_marshals.fill(0)
	for things: MultiMesh in [_stairs, _blocks, _cones, _marshallers]:
		for index: int in things.instance_count:
			things.set_instance_transform(index, Prop.HIDDEN)


## He walks out, holds up his lights until the plane stands, and walks back.
func _marshal(stand: int, course: PlaneCourse, now: float) -> void:
	var out: float = (now - course.parked_from() + MARSHAL_FROM) * MARSHAL_SPEED
	var back: float = (now - course.parked_from() - 0.6) * MARSHAL_SPEED
	var way: Vector2 = RampPlaces.MARSHALLER - MARSHAL_HOME
	if out <= 0.0 or back >= way.length():
		if _marshals[stand] == 1:
			_marshals[stand] = 0
			_marshallers.set_instance_transform(stand, Prop.HIDDEN)
		return
	_marshals[stand] = 1
	var gone: float = clampf(out, 0.0, way.length()) - clampf(back, 0.0, way.length())
	var at: Vector2 = MARSHAL_HOME + way.normalized() * gone
	# Looks where he goes, and to the plane while it comes.
	var angle: float = PI * 0.5
	if back > 0.0:
		angle = atan2(way.y, -way.x)
	elif out < way.length():
		angle = atan2(-way.y, way.x)
	_marshallers.set_instance_transform(
		stand,
		Transform3D(Basis(Vector3.UP, angle), Vector3(course.column + at.x, RampPlaces.LEVEL, at.y))
	)


func _build(stand: int, cell: Vector2i, width: float) -> void:
	var x: float = RampPlaces.column(cell)
	var door: MeshInstance3D = MeshInstance3D.new()
	door.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, "chute_door")
	door.material_override = Materials.prop()
	door.rotation_degrees.y = 90.0
	door.position = Vector3(x, DOOR_REST, cell.y + 0.5)
	add_child(door)
	_doors.append(door)
	var gear: Node3D = Node3D.new()
	add_child(gear)
	_gear.append(gear)
	# The number hangs over the chute and stands on the apron, so both belong together.
	var sign: Label3D = Prop.text(gear, str(stand + 1), Vector3(x, 2.36, 0.33), 0.62, Palette.TEXT)
	sign.outline_modulate = Palette.BACKGROUND_DEEP
	var number: Vector3 = Vector3(
		x + RampPlaces.NUMBER.x, RampPlaces.LEVEL + 0.02, RampPlaces.NUMBER.y
	)
	var ground: Label3D = Prop.text(gear, str(stand + 1), number, NUMBER_SIZE, Color.WHITE)
	ground.rotation_degrees.x = -90.0
	for model: String in GEAR:
		var at: Vector4 = GEAR[model]
		Prop.single(gear, model, Vector3(x + at.x, RampPlaces.LEVEL, at.y), at.z)
	var fence: Node3D = Node3D.new()
	add_child(fence)
	_fences.append(fence)
	for side: float in FENCE:
		Prop.single(fence, "barrier", Vector3(x + side, RampPlaces.LEVEL, FENCE_LINE), 90.0)
	Prop.single(self, "mast", Vector3(minf(x + 3.0, width - 0.7), RampPlaces.LEVEL, -0.3), 90.0)


func _hidden(model: String, count: int) -> MultiMesh:
	var places: Array[Transform3D] = []
	places.resize(count)
	places.fill(Prop.HIDDEN)
	return Prop.many(self, model, places)
