class_name Prop
extends RefCounted
## Places models of the building, single or many at once.

const LIVERY: StringName = &"livery"
## Where an instance of a MultiMesh is while nobody shall see it.
const HIDDEN: Transform3D = Transform3D(
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0.0, -50.0, 0.0)
)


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


## Many of the same model. The transforms may be changed later through the multimesh.
static func many(parent: Node3D, model: String, places: Array[Transform3D]) -> MultiMesh:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ModelLibrary.building(model)
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = multimesh
	node.material_override = Materials.prop()
	parent.add_child(node)
	return multimesh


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
	return ThemeDB.get_project_theme().get_font(&"font", &"HeaderLabel")
