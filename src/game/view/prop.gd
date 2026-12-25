class_name Prop
extends RefCounted
## Places models of the building, single or many at once.

const LIVERY: StringName = &"livery"
const PLAIN: Color = Color(0.75, 0.75, 0.75)
## Where an instance of a MultiMesh is while nobody shall see it.
const HIDDEN: Transform3D = Transform3D(
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0.0, -50.0, 0.0)
)
## So much of a field at its rim does not count when a thing reaches into it.
const RIM: float = 0.2


static func single(parent: Node3D, model: String, at: Vector3, turn: float = 0.0) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = ModelLibrary.building(model)
	node.material_override = Materials.prop()
	node.position = at
	node.rotation_degrees.y = turn
	parent.add_child(node)
	return node


static func paint(node: MeshInstance3D, color: Color) -> void:
	node.set_instance_shader_parameter(LIVERY, color)


## Many of the same model. The transforms may be changed later through the multimesh. What a model
## leaves to the airport is painted in `color`.
static func many(
	parent: Node3D, model: String, places: Array[Transform3D], color: Color = PLAIN
) -> MultiMesh:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ModelLibrary.building(model)
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = Materials.prop()
	if color != PLAIN:
		node.set_instance_shader_parameter(LIVERY, color)
	parent.add_child(node)
	return multimesh


## Reads `things` of a look, each with `model`, `at`, `turn` and sometimes `size`, and adds their
## places to `sorted` by model. `at` counts from `corner`.
static func sort_things(things: Array, corner: Vector3, sorted: Dictionary[String, Array]) -> void:
	for thing: Dictionary in things:
		var pair: Array = Fields.list(thing, "at")
		var x: float = pair[0]
		var z: float = pair[1]
		var size: float = Fields.number(thing, "size") if thing.has("size") else 1.0
		add_place(
			sorted,
			str(thing["model"]),
			turned(corner + Vector3(x, 0.0, z), Fields.number(thing, "turn"), size)
		)


static func add_place(sorted: Dictionary[String, Array], model: String, place: Transform3D) -> void:
	if not sorted.has(model):
		var none: Array[Transform3D] = []
		sorted[model] = none
	sorted[model].append(place)


## Places everything that was sorted by its model.
static func scatter(parent: Node3D, sorted: Dictionary[String, Array]) -> void:
	for model: String in sorted:
		var places: Array[Transform3D] = sorted[model]
		many(parent, model, places)


## The ground under a model at a place, seen from above, without its rim.
static func footprint(model: String, place: Transform3D) -> Rect2:
	var box: AABB = place * ModelLibrary.building(model).get_aabb()
	var rim: float = minf(RIM, minf(box.size.x, box.size.z) * 0.25)
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-rim)


static func turned(at: Vector3, degrees: float, size: float = 1.0) -> Transform3D:
	var basis: Basis = Basis(Vector3.UP, deg_to_rad(degrees)).scaled(Vector3.ONE * size)
	return Transform3D(basis, at)


static func text(
	parent: Node3D, words: String, at: Vector3, height: float, color: Color = Palette.TEXT
) -> Label3D:
	var label: Label3D = Label3D.new()
	style(label, words, height, color)
	label.position = at
	parent.add_child(label)
	return label


## Letters of this height, or as large as they fit into `most`.
static func fit(label: Label3D, height: float, most: float) -> void:
	var width: float = (
		label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, label.font_size).x
	)
	label.pixel_size = minf(height / label.font_size, most / maxf(width, 1.0))


## Words from the table of texts. They change with the language.
static func words(parent: Node3D, key: String, at: Vector3, height: float, color: Color) -> Label3D:
	var label: Label3D = text(parent, key, at, height, color)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	return label


## The letters of the airport, `height` high.
static func style(label: Label3D, words: String, height: float, color: Color) -> void:
	label.text = words
	label.font = get_font()
	label.font_size = 128
	label.pixel_size = height / 128.0
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS


static func get_font() -> Font:
	return ThemeDB.get_project_theme().get_font(&"font", &"SignText")
