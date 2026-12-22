class_name BagView
extends Node3D
## All bags and sorter trays. The simulation fills the buffers, the shader glides between two
## of them. Only what the camera can see is handed over.

const BELT_HEIGHT: float = 0.505
## The models from close to far, and the distance where each of them ends.
const LEVELS: PackedStringArray = ["", "_mid", "_far"]
const REACH: PackedFloat32Array = [30.0, 140.0, INF]
## With this many bags on screen they are plainer sooner.
const REACH_WHEN_MANY: PackedFloat32Array = [24.0, 60.0, INF]
const MANY: int = 2500

## Numbers per bag in a buffer.
const FLOATS: int = 20
## More ground than any airport has. Without it Godot looks at every bag after every step to find
## out where they are, and that takes ten times as long as sending them to the graphics card.
const BOUNDS: AABB = AABB(Vector3(-20.0, -2.0, -30.0), Vector3(600.0, 12.0, 400.0))
## Flags of the simulation, see sim::snapshot.
const READ: int = 32
const COAT: int = 512
const COATS: int = 8

## Meshes of all kinds, by level.
var _meshes: Array[Array] = []
var _bags: Array[MultiMeshInstance3D] = []
var _trays: MultiMeshInstance3D


func _ready() -> void:
	position.y = BELT_HEIGHT
	for level: String in LEVELS:
		var meshes: Array[Mesh] = []
		for kind: String in SimWorld.bag_kinds():
			meshes.append(ModelLibrary.mesh(ModelLibrary.BAGS, kind + level))
		_meshes.append(meshes)
	for mesh: Mesh in _meshes[0]:
		_bags.append(_instances(mesh, Materials.bag()))
	var tray: Mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, "tray")
	_trays = _instances(tray, Materials.tray())


## Bags of an airport with two floors can be on the one that is not on show.
func set_up(floors: int) -> void:
	for bags: MultiMeshInstance3D in _bags:
		bags.material_override = Materials.bag(floors)
	_trays.material_override = Materials.tray(floors)


## Takes over the last snapshot.
func refresh(sim: SimWorld, distance: float) -> void:
	var reach: PackedFloat32Array = REACH_WHEN_MANY if shown_count() > MANY else REACH
	var level: int = 0
	while distance > reach[level]:
		level += 1
	var meshes: Array[Mesh] = _meshes[level]
	for kind: int in _bags.size():
		if _bags[kind].multimesh.mesh != meshes[kind]:
			_bags[kind].multimesh.mesh = meshes[kind]
		fill(_bags[kind].multimesh, sim.bag_buffer(kind), sim.bags_shown(kind))
	fill(_trays.multimesh, sim.tray_buffer(), sim.trays_shown())


## What a bag outside of the simulation needs in the alpha of its color.
static func flags(symbol: int, serial: int) -> float:
	return READ + symbol - 1 + (serial * 5 >> 1) % COATS * COAT


func shown_count() -> int:
	var count: int = 0
	for bags: MultiMeshInstance3D in _bags:
		count += bags.multimesh.visible_instance_count
	return count


## The buffer has free room behind the bags on show, so that it rarely changes its size.
static func fill(multimesh: MultiMesh, buffer: PackedFloat32Array, count: int) -> void:
	var room: int = int(buffer.size() / float(FLOATS))
	if multimesh.instance_count != room:
		multimesh.instance_count = room
	multimesh.visible_instance_count = count
	if count > 0:
		multimesh.buffer = buffer


func _instances(mesh: Mesh, material: Material) -> MultiMeshInstance3D:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.custom_aabb = BOUNDS
	multimesh.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = material
	add_child(node)
	return node
