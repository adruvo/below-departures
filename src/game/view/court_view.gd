class_name CourtView
extends Node3D
## The yard in the open that the hall goes around: its ground, one step below the floor, and what
## stands there from the first day. What money builds there comes from WorksView.

## How far the yard lies below the floor of the hall.
const LEVEL: float = -0.45
const FAR: float = 1000.0


## `area` is the yard in fields, `foot` how deep its ground goes.
func set_up(area: Rect2, look: AirportLook, foot: float) -> void:
	if not area.has_area():
		return
	var ground: ShaderMaterial = Materials.fresh("surround")
	look.dress(ground, "court")
	# Nothing stands on it that would throw the dark line of the building all over the yard.
	ground.set_shader_parameter("block", Vector4(-FAR, -FAR, -FAR, -FAR))
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(area.size.x, LEVEL - foot, area.size.y)
	box.material = ground
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	var middle: Vector2 = area.get_center()
	node.position = Vector3(middle.x, (LEVEL + foot) * 0.5, middle.y)
	add_child(node)
	add_child(SceneryView.of(look.things_in_court(), 0.0))
