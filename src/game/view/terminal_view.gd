class_name TerminalView
extends Node3D
## The departures hall above the west wall: glass front, benches, plants, the big name, and what
## the look puts there (`hall`).

const LEVEL: float = DayLight.LEVEL
const FRONT: float = -13.0
const MODULE: float = 2.0

## The ground under everything that people walk around, seen from above.
var taken: Array[Rect2] = []


func set_up(airport: Airport, look: AirportLook) -> void:
	var length: float = airport.size.y
	var glass: Array[Transform3D] = []
	for index: int in int(length / MODULE):
		var at: Vector3 = Vector3(FRONT, LEVEL, (index + 0.5) * MODULE)
		glass.append(Prop.turned(at, 0.0))
	for index: int in int(-FRONT / MODULE):
		glass.append(Prop.turned(Vector3(-1.2 - index * MODULE, LEVEL, 0.1), 90.0))
	Prop.many(self, look.word("front"), glass)
	var is_furnished: bool = not look.hall().is_empty()
	var benches: Array[Transform3D] = []
	var plants: Array[Transform3D] = []
	for source: int in airport.source_count():
		var z: float = Floors.flat(airport.source_cell(source)).y + 4.0
		if is_furnished or z > length - 1.0 or airport.outwards(source) != Vector2.LEFT:
			continue
		for column: int in 3:
			benches.append(Prop.turned(Vector3(-3.4 - column * 2.6, LEVEL, z), 90.0))
		plants.append(Prop.turned(Vector3(-1.2, LEVEL, z), 40.0, 1.2))
		plants.append(Prop.turned(Vector3(-11.6, LEVEL, z - 0.4), 10.0, 1.4))
	_furnish({look.word("bench"): benches, look.word("plant"): plants})
	var things: Dictionary[String, Array] = {}
	var carpets: Dictionary[String, Array] = {}
	for thing: Dictionary in look.hall():
		var sorted: Dictionary[String, Array] = carpets if thing.has("flat") else things
		Prop.sort_things([thing], Vector3(0.0, LEVEL, 0.0), sorted)
	_furnish(things)
	Prop.scatter(self, carpets)
	var title: String = "AIRPORT_" + airport.id.to_upper()
	var name_sign: Label3D = Prop.text(
		self,
		tr(title),
		Vector3(FRONT + 0.12, LEVEL + 3.35, length * 0.5),
		1.5,
		look.color("letters")
	)
	name_sign.rotation_degrees.y = 90.0
	_beam(
		Vector3(FRONT, LEVEL + 3.3, length * 0.5),
		Vector3(0.16, 1.5, length * 0.86),
		look.color("board")
	)


func _furnish(things: Dictionary[String, Array]) -> void:
	Prop.scatter(self, things)
	for model: String in things:
		for place: Transform3D in things[model]:
			taken.append(Prop.footprint(model, place))


## The board behind the letters.
func _beam(at: Vector3, size: Vector3, color: Color) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.5
	box.material = paint
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.position = at
	add_child(node)
