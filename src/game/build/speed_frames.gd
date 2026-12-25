class_name SpeedFrames
extends Node3D
## Frames around fast and express belts while somebody lays belts: from working distance the three
## kinds look alike.

const COLORS: Dictionary[String, Color] = {
	"fast_belt": Color(0.52, 0.78, 0.92, 0.7), "express_belt": Color(1.0, 0.97, 0.88, 0.9)
}
const HEIGHT: float = 0.6

var _frames: Dictionary[String, MultiMesh] = {}


func _init() -> void:
	for kind: String in COLORS:
		var material: ShaderMaterial = Materials.fresh("marker")
		material.set_shader_parameter("fields", Vector2.ONE)
		material.set_shader_parameter("tint", COLORS[kind])
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2.ONE
		var frames: MultiMesh = MultiMesh.new()
		frames.transform_format = MultiMesh.TRANSFORM_3D
		frames.mesh = plane
		var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
		node.multimesh = frames
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_frames[kind] = frames


## Frames for the belts that stand on `floor` now.
func show_belts(sim: SimWorld, floor: int) -> void:
	for kind: String in _frames:
		var cells: Array[Vector2i] = []
		for belt: Dictionary in sim.parts_of(PartCatalog.index_of(kind)):
			if Floors.of(Fields.cell(belt)) == floor:
				cells.append(Fields.cell(belt))
		_frames[kind].instance_count = cells.size()
		for index: int in cells.size():
			var place: Vector3 = Floors.spot(cells[index], HEIGHT)
			_frames[kind].set_instance_transform(index, Transform3D(Basis.IDENTITY, place))


func count(kind: String) -> int:
	return _frames[kind].instance_count
