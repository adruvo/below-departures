class_name DuctView
extends Node3D
## The low ceiling: a bundle of ducts, pipes and cables over a piece of the hall where nothing tall
## can stand, and striped bars with a plate at its rim. Thin on purpose: what happens below counts.

const PIECE: int = 2
const KINDS: PackedStringArray = ["duct_a", "duct_b", "duct_c"]
const EDGE: String = "duct_edge"
## A bar hangs over every so many pieces of the rim.
const BAR_EVERY: int = 4
## Fields from north to south that one bundle stands for.
const BUNDLE_EVERY: float = 9.0
## How much of the ducts is gone while somebody builds below them.
const THIN: float = 0.88
const FADE_SECONDS: float = 0.25

var _airport: Airport
var _bundles: Array[MultiMeshInstance3D] = []
var _is_aside: bool = false
## How many ceilings are low: one whose pipes have moved out is not.
var _count: int = 0


func set_up(airport: Airport) -> void:
	_airport = airport
	refresh()


## Hangs everything anew when the pipes over a piece of the hall are gone.
func refresh() -> void:
	var areas: Array = _airport.low_ground()
	if areas.size() == _count:
		return
	_count = areas.size()
	_bundles.clear()
	for bundle: Node in get_children():
		bundle.queue_free()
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


## Lets the belts below be seen while a part is in the hand. The bars at the rim stay.
func step_aside(is_aside: bool) -> void:
	if is_aside == _is_aside or _bundles.is_empty():
		return
	_is_aside = is_aside
	var goal: float = THIN if is_aside else 0.0
	var fade: Tween = create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for bundle: MultiMeshInstance3D in _bundles:
		fade.tween_property(bundle, "transparency", goal, FADE_SECONDS)


func _hang(area: Rect2, places: Dictionary[String, Array]) -> void:
	var columns: int = int(area.size.x / PIECE)
	var rows: int = int(area.size.y / PIECE)
	var stretch: Vector2 = area.size / Vector2(columns, rows)
	var bundles: int = maxi(roundi(area.size.y / BUNDLE_EVERY), 1)
	for column: int in columns:
		var x: float = area.position.x + (column + 0.5) * stretch.x
		# Along x one kind goes on in the next.
		for bundle: int in bundles:
			var row: float = floorf(rows * (bundle + 0.5) / bundles) + 0.5
			var at: Vector2 = Vector2(x, area.position.y + row * stretch.y)
			places[KINDS[column % KINDS.size()]].append(_place(at, stretch.x / PIECE))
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
	if model != EDGE:
		_bundles.append(node)


static func _place(at: Vector2, stretch: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(at.x, 0.0, at.y))
