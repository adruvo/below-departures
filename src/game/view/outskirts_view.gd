class_name OutskirtsView
extends Node3D
## The country around the block of the airport, down to the edge of the picture: land or sea, and
## what grows there. `surround` and `outskirts` in the look of the airport describe it.

## Longer than any camera of the game can see.
const REACH: float = 1400.0
## Free ground around the block, more of it where the camera looks from.
const NEAR_BLOCK: float = 3.0
const NEAR_CAMERA: float = 7.0
## How far from the block things still stand.
const SETTLED: float = 46.0


## `block` is the ground plan of the airport with everything around it, `level` its foot.
func set_up(look: AirportLook, block: Rect2, level: float) -> void:
	position.y = level
	var land: ShaderMaterial = Materials.fresh("surround")
	land.set_shader_parameter(
		"block", Vector4(block.position.x, block.position.y, block.end.x, block.end.y)
	)
	# An airport that says nothing about it stands in more of its own land.
	land.set_shader_parameter("low", look.color("land_low", "land"))
	land.set_shader_parameter("high", look.color("land_high", "land"))
	if look.has_group("surround"):
		look.dress(land, "surround")
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * REACH
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = land
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var middle: Vector2 = block.get_center()
	ground.position = Vector3(middle.x, 0.0, middle.y)
	add_child(ground)
	if look.has_group("outskirts"):
		_settle(look.group("outskirts"), block)


## Scatters `models`, one of them for so many `fields`, in clusters rather than evenly.
func _settle(outskirts: Dictionary, block: Rect2) -> void:
	var models: Array = Fields.list(outskirts, "models")
	var kinds: Array[Array] = []
	for model: String in models:
		var none: Array[Transform3D] = []
		kinds.append(none)
	var kept_free: Rect2 = block.grow_individual(
		NEAR_BLOCK, NEAR_BLOCK, NEAR_CAMERA, NEAR_CAMERA
	)
	var area: Rect2 = block.grow(SETTLED)
	for index: int in int(area.get_area() / Fields.number(outskirts, "fields")):
		var share: Vector2 = Vector2(fposmod(index * 0.7549, 1.0), fposmod(index * 0.5698, 1.0))
		var at: Vector2 = area.position + share * area.size
		at += Vector2.from_angle(at.x * 0.31 + at.y * 0.17) * 4.0
		if kept_free.has_point(at):
			continue
		var size: float = 0.8 + fposmod(index * 0.37, 0.7)
		kinds[index % kinds.size()].append(
			Prop.turned(Vector3(at.x, 0.0, at.y), index * 77.0, size)
		)
	for kind: int in kinds.size():
		var places: Array[Transform3D] = kinds[kind]
		Prop.many(self, str(models[kind]), places)
