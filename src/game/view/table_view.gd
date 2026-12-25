class_name TableView
extends ViewLayer
## The table of the Model Room under and around a board. It takes the place of everything that
## stands around a real hall.

## What lies on the table: model, where it starts beside the board (0 west or north, 1 east or
## south of it), how far away from there, and how it is turned.
const THINGS: Array[Dictionary] = [
	{"model": "mug", "from": Vector2(0.0, 0.0), "at": Vector2(-5.4, 1.2), "turn": 200.0},
	{"model": "desk_lamp", "from": Vector2(0.0, 0.0), "at": Vector2(-6.0, -6.2), "turn": -40.0},
	{"model": "spare_box", "from": Vector2(1.0, 0.0), "at": Vector2(6.4, -1.0), "turn": -14.0},
	{"model": "tape", "from": Vector2(1.0, 0.0), "at": Vector2(3.6, 4.4), "turn": 0.0},
	{"model": "ruler", "from": Vector2(0.5, 0.0), "at": Vector2(1.5, -3.4), "turn": 3.0},
	{"model": "pencil", "from": Vector2(0.0, 1.0), "at": Vector2(-3.8, -1.0), "turn": 68.0},
	{"model": "screwdriver", "from": Vector2(1.0, 1.0), "at": Vector2(4.8, -1.6), "turn": 112.0},
	{"model": "paper_plane", "from": Vector2(0.4, 0.0), "at": Vector2(-4.0, -6.4), "turn": 28.0},
]
const FILE: String = "room/"
## The plate under the paper, how much wider it is, and its top under the floor.
const RIM: float = 0.5
const PLATE_TOP: float = -0.02
const TABLE_TOP: float = -0.42
## The table goes on further than anybody looks. The light falls off from the board outwards.
const TOP_SIZE: Vector2 = Vector2(700.0, 700.0)
const LIGHT: float = 1.5
const CHIP: Vector3 = Vector3(1.3, 0.3, 1.3)
const CHIP_AWAY: float = 2.0


## Of the parts of the picture of a hall only `kept` stay, the others are freed.
static func among(all: Array[ViewLayer], kept: Array[ViewLayer]) -> Array[ViewLayer]:
	var layers: Array[ViewLayer] = [TableView.new()]
	for layer: ViewLayer in all:
		if kept.has(layer) or layer is GateBoardView or layer is RoofLight:
			layers.append(layer)
		else:
			layer.free()
	return layers


func set_up(stage: ViewStage) -> void:
	lay_board(self, stage.airport)
	var size: Vector2 = stage.airport.size
	var middle: Vector3 = Vector3(size.x * 0.5, TABLE_TOP, size.y * 0.5)
	lay_top(self, middle, maxf(size.x, size.y) * LIGHT)
	for thing: Dictionary in THINGS:
		var from: Vector2 = thing["from"]
		var way: Vector2 = thing["at"]
		var turn: float = thing["turn"]
		var at: Vector2 = from * size + way
		Prop.single(self, FILE + str(thing["model"]), Vector3(at.x, TABLE_TOP, at.y), turn)


## The table itself, and how far the lamp lights it around `middle`.
static func lay_top(parent: Node3D, middle: Vector3, reach: float) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = TOP_SIZE
	var material: ShaderMaterial = Materials.fresh("table_top")
	material.set_shader_parameter(&"pool", Vector2(middle.x, middle.z))
	material.set_shader_parameter(&"reach", reach)
	var top: MeshInstance3D = MeshInstance3D.new()
	top.mesh = plane
	top.material_override = material
	top.position = middle
	parent.add_child(top)


## The plate with everything that is fixed on it: also for the small models in the drawers.
static func lay_board(parent: Node3D, airport: Airport) -> void:
	var size: Vector2 = airport.size
	var plate: MeshInstance3D = Prop.single(parent, FILE + "base_plate", Vector3.ZERO)
	plate.position = Vector3(size.x * 0.5, PLATE_TOP, size.y * 0.5)
	plate.scale = Vector3(size.x + RIM * 2.0, 1.0, size.y + RIM * 2.0)
	for source: int in airport.source_count():
		_stand_gate(parent, airport.source_cell(source), airport.outwards(source))
	for stand: int in airport.stand_count():
		var cell: Vector2i = airport.chute_cell(stand)
		var way: Vector2 = airport.way_out(stand)
		_stand_gate(parent, cell, way)
		_lay_chip(parent, airport, stand, Vector2(cell) + Vector2.ONE * 0.5 + way * CHIP_AWAY)


static func _stand_gate(parent: Node3D, cell: Vector2i, way: Vector2) -> void:
	var at: Vector2 = Vector2(cell) + Vector2.ONE * 0.5 + way * 0.5
	Prop.single(parent, FILE + "gate_block", Vector3(at.x, 0.0, at.y), -rad_to_deg(way.angle()))


## A painted chip behind a gate says which flight leaves from it.
static func _lay_chip(parent: Node3D, airport: Airport, stand: int, at: Vector2) -> void:
	for state: Dictionary in airport.flights():
		if Fields.whole(state, "stand") != stand:
			continue
		var index: int = Fields.whole(state, "id")
		var color: Color = airport.flight_color(index)
		var box: BoxMesh = BoxMesh.new()
		box.size = CHIP
		var paint: StandardMaterial3D = StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 0.5
		box.material = paint
		var chip: MeshInstance3D = MeshInstance3D.new()
		chip.mesh = box
		chip.position = Vector3(at.x, TABLE_TOP + CHIP.y * 0.5, at.y)
		parent.add_child(chip)
		var sign: Sprite3D = SignParts.picture(
			chip,
			Symbols.of(airport.flight_symbol(index)),
			Vector3(0.0, CHIP.y * 0.5 + 0.02, 0.0),
			CHIP.x * 0.8,
			FlightColors.ink_on(color)
		)
		sign.rotation_degrees.x = -90.0
		sign.no_depth_test = false
		return
