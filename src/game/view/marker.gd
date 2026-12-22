class_name Marker
extends MeshInstance3D
## A colored frame that lies over some fields.

const HEIGHT: float = 0.62

var _material: ShaderMaterial = Materials.fresh("marker")


func _init() -> void:
	mesh = PlaneMesh.new()
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func show_over(area: Rect2i, color: Color) -> void:
	var fields: Vector2 = Vector2(area.size)
	var plane: PlaneMesh = mesh
	plane.size = fields
	var middle: Vector2 = Vector2(area.position) + fields * 0.5
	position = Vector3(middle.x, HEIGHT, middle.y)
	_material.set_shader_parameter("fields", fields)
	_material.set_shader_parameter("tint", color)
	visible = true
