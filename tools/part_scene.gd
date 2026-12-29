extends Node3D
## One part as it stands in the pictures of the build bar: its model or models, bags where bags are,
## and an arrow in the colour the part has in the hall where it is the way that counts. Parts are
## small and dark in the bar, this is what tells them apart.

const DECK: float = 0.505
const PAINT_HEIGHT: float = 0.6

const CREAM: Color = Color("f7f1e2")
const FAST: Color = Color("54d6ff")
const EXPRESS: Color = Color("ff6bdb")
const SIDEWAYS: Color = Color("ff9a2e")
## Flight colours of the bags, and the symbol each of them has.
const FLIGHTS: PackedColorArray = [
	Color("2f7de1"), Color("e0559f"), Color("ff8a1f"), Color("2fae66"), Color("8c5ee8")
]

## Name of the model, x and z, turn.
const MODELS: Dictionary[String, Array] = {
	"belt": [["belt_straight", 0, 0, 0]],
	"fast_belt": [["fast_belt_straight", 0, 0, 0]],
	"express_belt": [["express_belt_straight", 0, 0, 0]],
	"diverter": [["diverter_mirrored", 0, 0, 0]],
	"lift": [["lift_up", 0, 0, 0]],
	"goods_lift": [["goods_lift_up", 0, 0, 0]],
	"sorter_track":
	[
		["sorter_track_left", 0, 0, 270],
		["sorter_track_straight", 1, 0, 0],
		["sorter_track_left", 2, 0, 180],
		["sorter_track_left", 2, 1, 90],
		["sorter_track_straight", 1, 1, 0],
		["sorter_track_left", 0, 1, 0],
	],
}
## Model of the bag, place, turn.
const BAGS: Dictionary[String, Array] = {
	"reader": [["trolley", Vector3(0.05, DECK, 0.0), 0]],
	"scanner": [["trolley", Vector3(-0.15, DECK, 0.0), 0], ["box", Vector3(2.2, DECK, 0.0), 0]],
	"foil_wrapper": [["instrument", Vector3(1.0, DECK, 0.0), 0]],
	"box_machine":
	[
		["trolley", Vector3(0.1, DECK, 1.0), 270],
		["trolley", Vector3(0.7, DECK, 1.0), 270],
		["cabin", Vector3(1.3, DECK, 1.0), 270],
		["trolley", Vector3(1.9, DECK, 1.0), 270],
		["cabin", Vector3(-0.1, DECK, 0.0), 0],
		["full_box", Vector3(2.0, DECK, 0.0), 0],
	],
	"hold_bar": [["trolley", Vector3(-0.35, DECK, 0.0), 0]],
	"second_look": [["duffel", Vector3(0.0, DECK, 0.0), 0]],
	"big_scanner": [["trolley", Vector3(-0.1, DECK, 0.0), 0], ["box", Vector3(2.15, DECK, 0.0), 0]],
	"store":
	[
		["trolley", Vector3(0.0, DECK, 0.0), 0],
		["box", Vector3(1.0, DECK, 0.0), 0],
		["duffel", Vector3(2.0, DECK, 0.0), 0],
		["trolley", Vector3(3.0, DECK, 0.0), 0],
		["cabin", Vector3(4.0, DECK, 0.0), 0],
	],
	"sorter_track":
	[
		["trolley", Vector3(0.1, 0.42, 0.75), 90],
		["box", Vector3(1.5, 0.42, 0.0), 0],
		["duffel", Vector3(1.4, 0.42, 1.0), 0],
	],
	"spiral": [["trolley", Vector3(1.0, -2.1, 1.0), 0]],
	"tower":
	[
		["trolley", Vector3(0.4, 0.7, 3.2), 0],
		["box", Vector3(1.5, 0.7, 3.2), 0],
		["duffel", Vector3(2.6, 0.7, 3.2), 0],
		["box", Vector3(0.4, 1.7, 3.2), 0],
		["trolley", Vector3(1.5, 1.7, 3.2), 0],
		["cabin", Vector3(2.6, 1.7, 3.2), 0],
		["duffel", Vector3(0.4, 2.7, 3.2), 0],
		["trolley", Vector3(2.6, 2.7, 3.2), 0],
	],
	"lift": [["trolley", Vector3(0.0, DECK, 0.0), 0]],
	"goods_lift": [["trolley", Vector3(0.0, DECK, 0.0), 0], ["box", Vector3(0.95, DECK, 0.0), 0]],
	"cart_start": [["trolley", Vector3(0.0, DECK, 0.0), 0], ["box", Vector3(1.0, DECK, 0.0), 0]],
	"lost_found": [["duffel", Vector3(0.0, DECK, 0.0), 0]],
}
## The way from which a part is seen, where another one shows more of it.
const FROM: Dictionary[String, Vector3] = {
	"belt": Vector3(0.2, 1.2, 0.75),
	"fast_belt": Vector3(0.2, 1.2, 0.75),
	"express_belt": Vector3(0.2, 1.2, 0.75),
	"crossing": Vector3(0.0, 1.0, 0.32),
	"splitter": Vector3(0.0, 1.0, 0.5),
	"diverter": Vector3(0.0, 1.2, 0.6),
	"sorter_track": Vector3(0.0, 1.0, 0.55),
	"sorter_exit": Vector3(0.3, 1.0, 0.7),
	"lift": Vector3(0.45, 0.4, 1.0),
	"goods_lift": Vector3(0.45, 0.4, 1.0),
}
const USUAL: Vector3 = Vector3(0.75, 0.85, 1.0)

## Everything there is, for the camera.
var bounds: AABB = AABB()


## `part` as in the catalogue.
func build(part: String) -> void:
	for piece: Array in MODELS.get(part, [[part, 0, 0, 0]]):
		var model: MeshInstance3D = MeshInstance3D.new()
		model.mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, str(piece[0]))
		model.material_override = Materials.machine()
		_put(model, Vector3(float(str(piece[1])), 0.0, float(str(piece[2]))), float(str(piece[3])))
	var number: int = part.hash() % FLIGHTS.size()
	for bag: Array in BAGS.get(part, []):
		var place: Vector3 = bag[1]
		_put(_bag(str(bag[0]), number), place, float(str(bag[2])))
		if part != "box_machine":
			number = (number + 1) % FLIGHTS.size()
	_paint(part)


static func way_to(part: String) -> Vector3:
	var way: Vector3 = FROM.get(part, USUAL)
	return way.normalized()


func _paint(part: String) -> void:
	match part:
		"belt":
			_chevrons(1, CREAM)
		"fast_belt":
			_chevrons(2, FAST)
		"express_belt":
			_chevrons(3, EXPRESS)
		"crossing":
			_arrow([Vector2(-0.4, 0.0), Vector2(0.4, 0.0)], CREAM)
			_arrow([Vector2(0.0, 0.4), Vector2(0.0, 0.14)], FAST, false)
			_arrow([Vector2(0.0, -0.12), Vector2(0.0, -0.4)], FAST)
		"splitter":
			_arrow([Vector2(-0.42, 0.0), Vector2(0.42, 0.0)], CREAM)
			_arrow([Vector2(0.0, 0.0), Vector2(0.0, -0.44)], SIDEWAYS)
			_arrow([Vector2(0.0, 0.0), Vector2(0.0, 0.44)], SIDEWAYS)
		"diverter":
			_arrow([Vector2(-0.42, -0.08), Vector2(0.44, -0.08)], CREAM)
			_arrow([Vector2(-0.1, -0.08), Vector2(-0.1, 0.5)], SIDEWAYS)
		"sorter_exit":
			_arrow([Vector2(-0.45, 0.0), Vector2(0.45, 0.0)], CREAM)
			_arrow([Vector2(0.0, 0.0), Vector2(0.0, 0.6)], SIDEWAYS)
		"lift":
			_up_and_down(Vector3(0.0, 2.3, 0.6))
		"goods_lift":
			_up_and_down(Vector3(0.45, 2.5, 0.7))


func _chevrons(count: int, color: Color) -> void:
	for index: int in count:
		var tip: float = 0.14 + (index - (count - 1) * 0.5) * 0.3
		var points: PackedVector2Array = [
			Vector2(tip, 0.0),
			Vector2(tip - 0.22, 0.31),
			Vector2(tip - 0.39, 0.31),
			Vector2(tip - 0.17, 0.0),
			Vector2(tip - 0.39, -0.31),
			Vector2(tip - 0.22, -0.31)
		]
		_flat(points, color)


## A line along `way` with a head at its end.
func _arrow(way: PackedVector2Array, color: Color, has_head: bool = true) -> void:
	const HALF: float = 0.065
	for index: int in way.size() - 1:
		var from: Vector2 = way[index]
		var to: Vector2 = way[index + 1]
		var along: Vector2 = (to - from).normalized()
		var side: Vector2 = along.orthogonal() * HALF
		var is_last: bool = index == way.size() - 2
		var end: Vector2 = to - along * 0.16 if is_last and has_head else to + along * HALF
		_flat([from - side, end - side, end + side, from + side], color)
		if is_last and has_head:
			var wide: Vector2 = along.orthogonal() * 0.17
			_flat([to, end - wide, end + wide], color)


## An arrow with two heads in front of what goes from floor to floor.
func _up_and_down(middle: Vector3) -> void:
	var half: PackedVector2Array = [
		Vector2(-0.2, 0.0),
		Vector2(-0.2, -0.7),
		Vector2(-0.55, -0.7),
		Vector2(0.0, -1.35),
		Vector2(0.55, -0.7),
		Vector2(0.2, -0.7),
		Vector2(0.2, 0.0)
	]
	for turn: float in [90.0, -90.0]:
		var arrow: MeshInstance3D = _flat(half, FAST)
		arrow.position = middle
		arrow.rotation_degrees.x = turn


func _flat(points: PackedVector2Array, color: Color) -> MeshInstance3D:
	var mesh: ArrayMesh = ArrayMesh.new()
	var vertices: PackedVector3Array = PackedVector3Array()
	for corner: int in Geometry2D.triangulate_polygon(points):
		vertices.append(Vector3(points[corner].x, 0.0, points[corner].y))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var shape: MeshInstance3D = MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = _color(color)
	_put(shape, Vector3(0.0, PAINT_HEIGHT, 0.0), 0.0)
	return shape


static func _color(color: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = color
	return paint


static func _bag(model: String, number: int) -> MultiMeshInstance3D:
	var bag: MultiMesh = MultiMesh.new()
	bag.transform_format = MultiMesh.TRANSFORM_3D
	bag.use_colors = true
	bag.use_custom_data = true
	bag.mesh = ModelLibrary.mesh(ModelLibrary.BAGS, model)
	bag.instance_count = 1
	bag.set_instance_transform(0, Transform3D.IDENTITY)
	var color: Color = FLIGHTS[number].srgb_to_linear()
	bag.set_instance_color(0, Color(color, BagView.flags(number + 1, 0)))
	bag.set_instance_custom_data(0, Color(0.0, 0.0, 0.0, 0.0))
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = bag
	instance.material_override = Materials.bag()
	return instance


func _put(thing: GeometryInstance3D, place: Vector3, turn: float) -> void:
	thing.position = place
	thing.rotation_degrees.y = turn
	add_child(thing)
	var box: AABB = thing.transform * thing.get_aabb()
	bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
