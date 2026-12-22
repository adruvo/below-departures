class_name DuctView
extends Node3D
## The low ceiling: a bundle of ducts, pipes and cables over a piece of the hall where nothing tall
## can stand, and striped bars with a plate at its rim. Thin on purpose: what happens below counts.

const PIECE: int = 2
const KINDS: PackedStringArray = ["duct_a", "duct_b", "duct_c"]
const EDGE: String = "duct_edge"
## A bar hangs over every so many pieces of the rim.
const BAR_EVERY: int = 4


## `areas` are the rectangles of the airport file.
func set_up(areas: Array) -> void:
	var places: Dictionary[String, Array] = {}
	for model: String in KINDS + PackedStringArray([EDGE]):
		var none: Array[Transform3D] = []
		places[model] = none
	for numbers: Array in areas:
		_hang(Fields.area(numbers), places)
	for model: String in places:
		var list: Array[Transform3D] = places[model]
		if not list.is_empty():
			_add(model, list)


func _hang(area: Rect2, places: Dictionary[String, Array]) -> void:
	var columns: int = int(area.size.x / PIECE)
	var rows: int = int(area.size.y / PIECE)
	var stretch: Vector2 = area.size / Vector2(columns, rows)
	var middle: float = area.position.y + (floorf(rows * 0.5) + 0.5) * stretch.y
	for column: int in columns:
		var x: float = area.position.x + (column + 0.5) * stretch.x
		# Along x one kind goes on in the next.
		places[KINDS[column % KINDS.size()]].append(_place(Vector2(x, middle), stretch.x / PIECE))
		if column % BAR_EVERY == BAR_EVERY >> 1:
			places[EDGE].append(_place(Vector2(x, area.end.y), stretch.x / PIECE))


func _add(model: String, places: Array[Transform3D]) -> void:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, model)
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = Materials.machine()
	add_child(node)


static func _place(at: Vector2, stretch: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(at.x, 0.0, at.y))
