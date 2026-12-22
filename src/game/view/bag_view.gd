class_name BagView
extends Node3D
## All bags and sorter trays. The simulation fills the buffers, the shader glides between two
## of them. Only what the camera can see is handed over.

const BELT_HEIGHT: float = 0.505
## Beyond this distance the plain models take over.
const FAR_DISTANCE: float = 46.0

## Flags of the simulation, see sim::snapshot.
const READ: int = 32
const COAT: int = 512
const COATS: int = 8

var _near: Array[Mesh] = []
var _far: Array[Mesh] = []
var _bags: Array[MultiMeshInstance3D] = []
var _trays: MultiMeshInstance3D


func _ready() -> void:
	position.y = BELT_HEIGHT
	for kind: String in SimWorld.bag_kinds():
		_near.append(ModelLibrary.mesh(ModelLibrary.BAGS, kind))
		_far.append(ModelLibrary.mesh(ModelLibrary.BAGS, kind + "_far"))
		_bags.append(_instances(_near[-1], Materials.bag()))
	var tray: Mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, "tray")
	_trays = _instances(tray, Materials.fresh("tray"))


## Takes over the last snapshot. `window` is the part of the floor on screen.
func refresh(sim: SimWorld, window: Rect2, distance: float) -> void:
	var meshes: Array[Mesh] = _far if distance > FAR_DISTANCE else _near
	for kind: int in _bags.size():
		if _bags[kind].multimesh.mesh != meshes[kind]:
			_bags[kind].multimesh.mesh = meshes[kind]
		_fill(_bags[kind].multimesh, sim.bag_buffer(kind, window))
	_fill(_trays.multimesh, sim.tray_buffer(window))


## What a bag outside of the simulation needs in the alpha of its color.
static func flags(symbol: int, serial: int) -> float:
	return READ + symbol - 1 + (serial * 5 >> 1) % COATS * COAT


func shown_count() -> int:
	var count: int = 0
	for bags: MultiMeshInstance3D in _bags:
		count += bags.multimesh.instance_count
	return count


func _fill(multimesh: MultiMesh, buffer: PackedFloat32Array) -> void:
	var count: int = int(buffer.size() / 20.0)
	if multimesh.instance_count != count:
		multimesh.instance_count = count
	if count > 0:
		multimesh.buffer = buffer


func _instances(mesh: Mesh, material: Material) -> MultiMeshInstance3D:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	# The bounds follow the airport, not the few bags on screen.
	node.custom_aabb = AABB(Vector3(-20.0, -2.0, -30.0), Vector3(600.0, 12.0, 400.0))
	add_child(node)
	return node
