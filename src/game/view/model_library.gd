class_name ModelLibrary
extends RefCounted
## Meshes from the files that art/blender writes, by the name of their node.

const BAGS: String = "res://assets/models/bags.glb"
const MACHINES: String = "res://assets/models/machines.glb"
const BUILDINGS: String = "res://assets/models/%s.glb"
## What stands in every airport.
const EVERYWHERE: String = "airport"

static var _files: Dictionary[String, Dictionary] = {}


static func mesh(file: String, model: String) -> Mesh:
	if not _files.has(file):
		_files[file] = _read(file)
	var found: Mesh = _files[file].get(model)
	assert(found != null, "%s has no model %s" % [file, model])
	return found


## Something of the building or around it. "alpine/lamp" is the lamp in alpine.glb.
static func building(model: String) -> Mesh:
	var path: PackedStringArray = model.split("/")
	var file: String = EVERYWHERE if path.size() == 1 else path[0]
	return mesh(BUILDINGS % file, path[-1])


static func _read(file: String) -> Dictionary:
	var meshes: Dictionary = {}
	var scene: PackedScene = load(file)
	var root: Node = scene.instantiate()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		meshes[String(instance.name)] = instance.mesh
	root.free()
	return meshes
