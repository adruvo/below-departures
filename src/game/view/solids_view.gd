class_name SolidsView
extends Node3D
## What the hall is built around: pillars, and blocks where the ground was never dug away. A block
## looks like a house in the hall: walls of the airport on every side that somebody can see.

const LEVEL: float = GroundView.LEVEL
## Walls stand this far inside the fields of the block, so that nothing sticks out of them.
const SKIN: float = 0.26
const KERB: float = 0.14
const KERB_WIDTH: float = 0.3
## On a table it is a block of wood.
const ON_TABLE: float = 1.1


## `earth` covers what no wall hides.
func set_up(airport: Airport, look: AirportLook, earth: Material) -> void:
	var pillars: Array[Transform3D] = []
	var walls: Dictionary[String, Array] = {}
	var kerb: StandardMaterial3D = StandardMaterial3D.new()
	kerb.albedo_color = look.color("kerb")
	kerb.roughness = 0.6
	var solids: Array = airport.map["solid"]
	for solid: Array in solids:
		var area: Rect2 = Fields.area(solid)
		if Floors.of(Vector2i(area.position)) > 0:
			# A pillar goes through both floors and is built from the ground up.
			continue
		if look.is_table():
			_block(area.grow(-SKIN), 0.0, ON_TABLE, kerb)
			continue
		if area.size == Vector2.ONE:
			var middle: Vector2 = area.get_center()
			pillars.append(Prop.turned(Vector3(middle.x, 0.0, middle.y), 0.0))
			continue
		_build_block(area, look, earth, kerb, walls)
	Prop.many(self, look.word("pillar"), pillars)
	Prop.scatter(self, walls)


func _build_block(
	area: Rect2,
	look: AirportLook,
	earth: Material,
	kerb: Material,
	walls: Dictionary[String, Array]
) -> void:
	var core: Rect2 = area
	# In the west and in the north the outer walls of the hall stand already.
	if core.position.x > 0.0:
		core = core.grow_side(SIDE_LEFT, -SKIN)
		_line(area.position, Vector2(area.position.x, area.end.y), 180.0, look, walls)
	if core.position.y > 0.0:
		core = core.grow_side(SIDE_TOP, -SKIN)
		_line(area.position, Vector2(area.end.x, area.position.y), 90.0, look, walls)
	core = core.grow_individual(0.0, 0.0, -SKIN, -SKIN)
	_line(Vector2(area.end.x, area.position.y), area.end, 0.0, look, walls)
	_line(Vector2(area.position.x, area.end.y), area.end, -90.0, look, walls)
	_block(core, 0.0, LEVEL, earth)
	for rim: Rect2 in [
		Rect2(area.position.x, area.end.y - KERB_WIDTH, area.size.x, KERB_WIDTH),
		Rect2(area.end.x - KERB_WIDTH, area.position.y, KERB_WIDTH, area.size.y - KERB_WIDTH),
	]:
		_block(rim, LEVEL, LEVEL + KERB, kerb)


## Walls from one corner to the next. `turn` says where they look: 0 is east.
func _line(
	from: Vector2, to: Vector2, turn: float, look: AirportLook, walls: Dictionary[String, Array]
) -> void:
	var length: float = from.distance_to(to)
	var count: int = maxi(roundi(length / HallWalls.WALL), 1)
	var inwards: Vector2 = -Vector2.from_angle(deg_to_rad(-turn)) * SKIN
	var plain: Array[String] = []
	for model: String in look.walls:
		if not look.walls_with_furniture.has(model) and not plain.has(model):
			plain.append(model)
	for index: int in count:
		var at: Vector2 = from.lerp(to, (index + 0.5) / count) + inwards
		var place: Transform3D = Prop.turned(Vector3(at.x, 0.0, at.y), turn)
		var stretch: float = length / (count * HallWalls.WALL)
		place.basis *= Basis.from_scale(Vector3(1.0, 1.0, stretch))
		Prop.add_place(walls, plain[index % plain.size()], place)


func _block(area: Rect2, low: float, high: float, material: Material) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(area.size.x, high - low, area.size.y)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.material_override = material
	var middle: Vector2 = area.get_center()
	node.position = Vector3(middle.x, (low + high) * 0.5, middle.y)
	add_child(node)
