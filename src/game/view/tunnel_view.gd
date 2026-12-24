class_name TunnelView
extends ViewLayer
## Where the baggage tractors of the apron pass below the building: a road through the hall between
## two striped kerbs, with a gate at each end. Nothing stands on it, only carts fly across.

const ASPHALT: Color = Color(0.27, 0.275, 0.3)
const PAINT: Color = Color(0.93, 0.92, 0.86)
const CONCRETE: Color = Color(0.5, 0.5, 0.49)
const STRIPES: PackedColorArray = [Color(1.0, 0.76, 0.12), Color(0.1, 0.1, 0.11)]
const LAMP: Color = Color(1.0, 0.72, 0.36)
const ROAD: float = 0.03
const KERB: Vector3 = Vector3(0.5, 0.34, 0.16)
const DASH: Vector3 = Vector3(0.7, 0.01, 0.07)
const DASH_EVERY: float = 1.5
const LAMP_EVERY: float = 3.0
const LAMP_SIZE: Vector3 = Vector3(0.16, 0.12, 0.1)
const LAMP_GLOW: float = 2.4
## The gate a road ends in: how deep it is, how high, and how thick its frame.
const HOOD: Vector3 = Vector3(1.1, 1.7, 0.2)
## A tractor and its carts, how far behind each other, and how fast they are, in fields a second.
const TRAIN: PackedStringArray = ["tug", "cart", "cart"]
const COUPLING: float = 1.25
const SPEED: float = 2.6
## Fields between two trains in the same lane.
const GAP: float = 17.0


## One lane of a road with everything that drives on it.
class Lane:
	var from: Vector3
	var way: Vector3
	var length: float
	var start: float
	var cars: Array[MeshInstance3D] = []


var _airport: Airport
var _lanes: Array[Lane] = []
## How many roads are to be seen: one that goes below the floor is not.
var _count: int = 0
var _seconds: float = 0.0


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	refresh_books()


## Builds the roads anew when one of them was sent below the floor.
func refresh_books() -> void:
	var areas: Array = Land.tunnels(_airport)
	if areas.size() == _count:
		return
	_count = areas.size()
	_lanes.clear()
	for road: Node in get_children():
		road.queue_free()
	for numbers: Array in areas:
		_build(Fields.area(numbers))
	_drive()


func move(moment: ViewMoment) -> void:
	_seconds += moment.seconds
	_drive()


func _drive() -> void:
	for lane: Lane in _lanes:
		var round_trip: float = maxf(GAP, lane.length + TRAIN.size() * COUPLING)
		for index: int in lane.cars.size():
			var ahead: float = _seconds * SPEED + lane.start - index * COUPLING
			var at: float = fposmod(ahead, round_trip)
			var car: MeshInstance3D = lane.cars[index]
			car.visible = at > HOOD.x * 0.5 and at < lane.length - HOOD.x * 0.5
			car.position = lane.from + lane.way * at


func _build(area: Rect2) -> void:
	var is_long: bool = area.size.x > area.size.y
	var length: float = maxf(area.size.x, area.size.y)
	var width: float = minf(area.size.x, area.size.y)
	# Drawn along x from its western or northern end, then turned to where it lies.
	var road: Node3D = Node3D.new()
	add_child(road)
	road.position = Vector3(area.position.x, 0.0, area.get_center().y)
	if not is_long:
		road.position = Vector3(area.get_center().x, 0.0, area.position.y)
		road.rotation_degrees.y = -90.0
	_box(road, Vector3(length, ROAD, width), Vector3(length * 0.5, ROAD * 0.5, 0.0), ASPHALT)
	_paint_middle(road, length)
	for side: float in [-1.0, 1.0]:
		var edge: float = side * (width - KERB.z) * 0.5
		_build_kerb(road, length, edge)
		_hang_lamps(road, length, edge)
		_open_lane(road, length, side * width * 0.24, side)
	for end: float in [0.0, length]:
		_build_gate(road, end, width, 1.0 if end == 0.0 else -1.0)


func _paint_middle(road: Node3D, length: float) -> void:
	var places: Array[Vector3] = []
	var at: float = HOOD.x + DASH_EVERY * 0.5
	while at < length - HOOD.x:
		places.append(Vector3(at, ROAD + DASH.y * 0.5, 0.0))
		at += DASH_EVERY
	_boxes(road, DASH, places, _plain(PAINT))


func _build_kerb(road: Node3D, length: float, edge: float) -> void:
	for color: int in STRIPES.size():
		var places: Array[Vector3] = []
		for index: int in range(color, roundi(length / KERB.x), STRIPES.size()):
			places.append(Vector3((index + 0.5) * KERB.x, KERB.y * 0.5, edge))
		_boxes(road, KERB, places, _plain(STRIPES[color]))


func _hang_lamps(road: Node3D, length: float, edge: float) -> void:
	var glow: StandardMaterial3D = _plain(LAMP)
	glow.emission_enabled = true
	glow.emission = LAMP
	glow.emission_energy_multiplier = LAMP_GLOW
	var places: Array[Vector3] = []
	var at: float = LAMP_EVERY * 0.5
	while at < length:
		places.append(Vector3(at, KERB.y + LAMP_SIZE.y * 0.5, edge))
		at += LAMP_EVERY
	_boxes(road, LAMP_SIZE, places, glow)


## The mouth of the tunnel: a frame of concrete with the dark behind it.
func _build_gate(road: Node3D, end: float, width: float, inwards: float) -> void:
	var middle: float = end + inwards * HOOD.x * 0.5
	for side: float in [-1.0, 1.0]:
		var post: Vector3 = Vector3(middle, HOOD.y * 0.5, side * (width + HOOD.z) * 0.5)
		_box(road, Vector3(HOOD.x, HOOD.y, HOOD.z), post, CONCRETE)
	var roof: Vector3 = Vector3(HOOD.x, HOOD.z, width + HOOD.z * 2.0)
	_box(road, roof, Vector3(middle, HOOD.y + HOOD.z * 0.5, 0.0), CONCRETE)
	var dark: Vector3 = Vector3(0.05, HOOD.y, width)
	_box(road, dark, Vector3(end + inwards * HOOD.x * 0.4, HOOD.y * 0.5, 0.0), Color.BLACK)


## Trains keep to the right, one way on this side and the other way on that one.
func _open_lane(road: Node3D, length: float, across: float, side: float) -> void:
	var lane: Lane = Lane.new()
	lane.length = length
	lane.way = Vector3(side, 0.0, 0.0)
	lane.from = Vector3(0.0 if side > 0.0 else length, ROAD, across)
	lane.start = GAP * (0.2 + 0.31 * _lanes.size())
	for model: String in TRAIN:
		lane.cars.append(Prop.single(road, model, lane.from, 0.0 if side > 0.0 else 180.0))
	_lanes.append(lane)


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.material_override = _plain(color)
	node.position = at
	parent.add_child(node)


func _boxes(parent: Node3D, size: Vector3, places: Array[Vector3], paint: Material) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = places.size()
	for index: int in places.size():
		many.set_instance_transform(index, Transform3D(Basis.IDENTITY, places[index]))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	parent.add_child(node)


static func _plain(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	return material
