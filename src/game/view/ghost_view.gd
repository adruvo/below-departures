class_name GhostView
extends Node3D
## Shows what the tool in the player's hand would build, before it is built. Arrows on the floor say
## where bags get into a machine (white) and where they leave it (yellow).

const FITS: Color = Color("53d6ff")
const REFUSED: Color = Color("ff5147")

const WAY_IN: Color = Color.WHITE
const WAY_OUT: Color = Color("ffc72c")
const ARROW_HEIGHT: float = 0.66
## Numbers of a way in `SimWorld.ways_of`.
const WAY_NUMBERS: int = 4
## A copied hall would drown in arrows.
const MOST_WAYS: int = 12

var _arrows: MultiMesh = MultiMesh.new()
var _groups: Array[MultiMesh] = []
var _material: ShaderMaterial = Materials.fresh("ghost")


func _ready() -> void:
	position.y = 0.02
	for model: String in SimWorld.model_names():
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, model)
		_groups.append(multimesh)
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = multimesh
		node.material_override = _material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_add_arrows()


func show_parts(sim: SimWorld, parts: Array, fits: bool) -> void:
	_material.set_shader_parameter("tint", FITS if fits else REFUSED)
	var buffers: Array[PackedFloat32Array] = sim.preview_models(parts)
	for group: int in _groups.size():
		var count: int = int(buffers[group].size() / float(MachineView.STRIDE))
		_groups[group].instance_count = count
		if count > 0:
			_groups[group].buffer = buffers[group]
	_show_ways(sim.ways_of(parts))


func _show_ways(ways: PackedInt32Array) -> void:
	var count: int = int(ways.size() / float(WAY_NUMBERS))
	_arrows.instance_count = count if count <= MOST_WAYS else 0
	for index: int in _arrows.instance_count:
		var first: int = index * WAY_NUMBERS
		var field: Vector2i = Vector2i(ways[first], ways[first + 1])
		var turn: Basis = Basis(Vector3.UP, -PI * 0.5 * ways[first + 2])
		_arrows.set_instance_transform(index, Transform3D(turn, Floors.spot(field, ARROW_HEIGHT)))
		_arrows.set_instance_color(index, WAY_IN if ways[first + 3] == 1 else WAY_OUT)


func _add_arrows() -> void:
	_arrows.transform_format = MultiMesh.TRANSFORM_3D
	_arrows.use_colors = true
	_arrows.mesh = _arrow()
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _arrows
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.no_depth_test = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override = paint
	add_child(node)


## A flat arrow that points to the east, a little smaller than a field.
static func _arrow() -> ArrayMesh:
	var points: PackedVector2Array = [
		Vector2(-0.36, -0.12),
		Vector2(0.02, -0.12),
		Vector2(0.02, -0.32),
		Vector2(0.38, 0.0),
		Vector2(0.02, 0.32),
		Vector2(0.02, 0.12),
		Vector2(-0.36, 0.12),
	]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in Geometry2D.triangulate_polygon(points):
		tool.set_color(Color.WHITE)
		tool.add_vertex(Vector3(points[index].x, 0.0, points[index].y))
	return tool.commit()


func clear() -> void:
	_arrows.instance_count = 0
	for group: MultiMesh in _groups:
		group.instance_count = 0
