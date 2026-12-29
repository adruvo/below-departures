class_name ModelLibrary
extends RefCounted
## Meshes from the files that art/blender writes, by the name of their node.

const BAGS: String = "res://assets/models/bags.glb"
const MACHINES: String = "res://assets/models/machines.glb"
const BUILDINGS: String = "res://assets/models/%s.glb"
## What stands in every airport.
const EVERYWHERE: String = "airport"

static var _files: Dictionary[String, Dictionary] = {}
## Files that are read beside the game, and the task that does it.
static var _coming: Dictionary[String, Dictionary] = {}
static var _task: int = -1


## Reads the files of these buildings beside the game, so that nobody waits for them later.
static func fetch(models: PackedStringArray) -> void:
	_receive()
	var files: PackedStringArray = []
	for model: String in models:
		var file: String = file_of(model)
		if not _files.has(file) and not files.has(file):
			files.append(file)
	if not files.is_empty():
		_task = WorkerThreadPool.add_task(_fetch.bind(files))


static func mesh(file: String, model: String) -> Mesh:
	if not _files.has(file):
		_receive()
	if not _files.has(file):
		_files[file] = _read(file)
	var found: Mesh = _files[file].get(model)
	assert(found != null, "%s has no model %s" % [file, model])
	return found


## Something of the building or around it. "alpine/lamp" is the lamp in alpine.glb.
static func building(model: String) -> Mesh:
	return mesh(file_of(model), model.get_slice("/", model.get_slice_count("/") - 1))


static func file_of(model: String) -> String:
	return BUILDINGS % (model.get_slice("/", 0) if model.contains("/") else EVERYWHERE)


static func _fetch(files: PackedStringArray) -> void:
	for file: String in files:
		_coming[file] = _read(file)


## Takes what was read, and waits for it when it is not there yet.
static func _receive() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_files.merge(_coming)
	_coming.clear()


static func _read(file: String) -> Dictionary:
	var meshes: Dictionary = {}
	var scene: PackedScene = load(file)
	var root: Node = scene.instantiate()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		meshes[String(instance.name)] = instance.mesh
	root.free()
	return meshes
