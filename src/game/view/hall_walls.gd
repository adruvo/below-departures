class_name HallWalls
extends Node3D
## The walls behind the pit, in the north and in the west, with their lamps. The walls of a look
## take turns, and only a plain one stands behind a gate or an opening. Beside a carousel is the
## window behind which the families wait.

const WALL: float = 4.0
## Height of the lamps, and fields from one to the next.
const LAMP: float = 3.3
const LAMPS_APART: float = 8.0

var _look: AirportLook
## Where the walls of every model stand.
var _places: Dictionary[String, Array] = {}


## `yard` is how far the north wall goes on beside the hall.
func set_up(airport: Airport, look: AirportLook, yard: float) -> void:
	_look = look
	var size: Vector2 = Vector2(airport.size)
	for model: String in look.walls + PackedStringArray([look.word("wall_plain")]):
		var empty: Array[Transform3D] = []
		_places[model] = empty
	var gates: Array[float] = []
	for stand: int in Doors.gates(airport):
		gates.append(airport.chute_cell(stand).x + 0.5)
	var openings: Array[float] = []
	for source: int in airport.source_count():
		if airport.is_hatch(source):
			gates.append(airport.source_cell(source).x + 0.5)
		elif airport.outwards(source) == Vector2.LEFT:
			openings.append(Floors.flat(airport.source_cell(source)).y + 0.5)
	var families: Array[float] = []
	for stand: int in range(Doors.gates(airport), airport.stand_count()):
		if airport.way_out(stand) == Vector2.LEFT:
			openings.append(airport.chute_cell(stand).y + 0.5)
			families.append(openings[-1] + WALL * 0.5)
			_places[look.word("wall_family")] = [] as Array[Transform3D]
	_build_north(size.x, yard, gates)
	_build_west(size.y, openings, families)
	for model: String in _places:
		var list: Array[Transform3D] = _places[model]
		Prop.many(self, model, list)
	_hang_lamps(size)


func _build_north(length: float, yard: float, gates: Array[float]) -> void:
	var count: int = roundi(length / WALL)
	var stretch: float = length / (count * WALL)
	for index: int in count:
		var basis: Basis = Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(1, 1, stretch))
		var at: Vector3 = Vector3((index + 0.5) * WALL * stretch, 0.0, 0.0)
		_places[_wall(index, at.x, gates)].append(Transform3D(basis, at))
	var beside: int = roundi(yard / WALL)
	for index: int in beside:
		var at: Vector3 = Vector3(length + (index + 0.5) * yard / beside, 0.0, 0.0)
		_places[_wall(count + index, at.x, gates)].append(Prop.turned(at, -90.0))


func _build_west(length: float, openings: Array[float], families: Array[float]) -> void:
	var count: int = roundi(length / WALL)
	# A look with walls for every pier starts with those of the first one, and the west side is hers.
	var walls_of_it: int = mini(_look.walls.size(), roundi(_look.number("pier", "", 4000.0) / WALL))
	var first: int = 0 if walls_of_it < _look.walls.size() else 3
	var stretch: float = length / (count * WALL)
	for index: int in count:
		var basis: Basis = Basis.from_scale(Vector3(1.0, 1.0, stretch))
		var at: Vector3 = Vector3(0.0, 0.0, (index + 0.5) * WALL * stretch)
		var model: String = _wall(first + index % walls_of_it, at.z, openings)
		if families.any(func(middle: float) -> bool: return absf(middle - at.z) < WALL * 0.5):
			model = _look.word("wall_family")
		_places[model].append(Transform3D(basis, at))


func _hang_lamps(size: Vector2) -> void:
	if _look.word("wall_lamp").is_empty():
		return
	var lamps: Array[Transform3D] = []
	for index: int in int(size.x / LAMPS_APART):
		lamps.append(Prop.turned(Vector3(4.5 + index * LAMPS_APART, LAMP, 0.05), -90.0))
	for index: int in int(size.y / LAMPS_APART):
		lamps.append(Prop.turned(Vector3(0.05, LAMP, 2.6 + index * LAMPS_APART), 0.0))
	Prop.many(self, _look.word("wall_lamp"), lamps)


## Walls take turns. Only one with nothing in the way may stand behind a gate, `openings` says
## where those are along the wall.
func _wall(index: int, middle: float, openings: Array[float]) -> String:
	var wanted: String = _look.walls[index % _look.walls.size()]
	for opening: float in openings:
		if _look.walls_with_furniture.has(wanted) and absf(opening - middle) < WALL * 0.5 + 0.4:
			return _look.word("wall_plain")
	return wanted
