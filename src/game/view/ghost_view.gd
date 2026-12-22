class_name GhostView
extends Node3D
## Shows what the tool in the player's hand would build, before it is built.

const FITS: Color = Color("53d6ff")
const REFUSED: Color = Color("ff5147")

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


func show_parts(sim: SimWorld, parts: Array, fits: bool) -> void:
	_material.set_shader_parameter("tint", FITS if fits else REFUSED)
	var buffers: Array[PackedFloat32Array] = sim.preview_models(parts)
	for group: int in _groups.size():
		var count: int = int(buffers[group].size() / float(MachineView.STRIDE))
		_groups[group].instance_count = count
		if count > 0:
			_groups[group].buffer = buffers[group]


func clear() -> void:
	for group: MultiMesh in _groups:
		group.instance_count = 0
