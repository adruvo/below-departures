class_name CrowdView
extends Node3D
## Passengers in the terminal: they walk in, stand at a desk until the belt takes their bag and
## walk on to the gates. How many there are follows the bags the simulation checks in. Others are
## early and stroll between the benches and the windows.

const LEVEL: float = DayLight.LEVEL
const LOOKS: int = 6
const PER_LOOK: int = 9
## A football team, all in the same shirt.
const PLAYERS: int = 22
const GAP: float = 0.62
const DOOR_X: float = -12.5
const DESK_X: float = -2.2
const GATE_Z: float = -3.2
const AISLE_X: float = DESK_X - 0.7
## Where people from an east side leave through the north wall of their yard.
const YARD_Z: float = 0.6
## In front of the cups, see CupView. Nobody strolls further north, or they would walk through them.
const CUPS_Z: float = 2.7
const STROLLERS: int = 14
const HIDDEN: Transform3D = Transform3D(
	Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0.0, -50.0, 0.0)
)

var _groups: Array[MultiMesh] = []
var _free: Array[Vector2i] = []
var _free_players: Array[Vector2i] = []
## The hall where the team checks in now, -1 without one.
var _team_hall: int = -1
var _lines: Array[Array] = []
var _leaving: Array[Walker] = []
var _strollers: Array[Walker] = []
var _spots: PackedVector2Array = PackedVector2Array()
var _desks: PackedVector2Array = PackedVector2Array()
var _wanted: PackedInt32Array = PackedInt32Array()
## East end of the pit. Whoever is beyond it stands in the yard, at the level of the machine.
var _east: float = 0.0


func set_up(airport: Airport, look: AirportLook) -> void:
	_east = airport.size.x
	for person: int in LOOKS:
		_free.append_array(_add_people("passenger_%d" % person, PER_LOOK))
	_free_players = _add_people("player", PLAYERS)
	_free.shuffle()
	for source: int in airport.source_count():
		var middle: float = Floors.flat(airport.source_cell(source)).y + 0.5
		for side: float in [-1.0, 1.0]:
			var is_east: bool = airport.is_east(source)
			var desk: Vector2 = Vector2(
				_east - DESK_X if is_east else DESK_X, middle + side * 1.1
			)
			_desks.append(desk)
			var line: Array[Walker] = []
			_lines.append(line)
			_wanted.append(0)
			var node: MeshInstance3D = Prop.single(
				self,
				"desk",
				Vector3(desk.x + (-0.9 if is_east else 0.9), _level_at(desk), desk.y),
				0.0 if is_east else 180.0
			)
			Prop.paint(node, look.color("desk"))
		for step: int in 4:
			if airport.is_east(source):
				break
			_spots.append(Vector2(-4.0 - step * 2.3, minf(middle + 2.7, airport.size.y - 0.8)))
	for step: int in int(airport.size.y / 2.6):
		_spots.append(Vector2(DOOR_X + 0.6 + (step % 3) * 0.7, CUPS_Z + step * 2.4))
		_spots.append(Vector2(-3.8 - (step % 4) * 1.5, CUPS_Z + (step % 2) * 0.5))
	for stroller: int in STROLLERS:
		var place: Vector2i = _free.pop_front()
		_strollers.append(Walker.create(place.x, place.y, _spots[stroller * 5 % _spots.size()]))


## One bag of this hall went down: the first passenger is done.
func serve(source: int) -> void:
	var line: int = source * 2
	if _lines[line + 1].size() > _lines[line].size():
		line += 1
	if _lines[line].is_empty():
		return
	var walker: Walker = _lines[line].pop_front()
	# Past the desk first: straight to the planes would lead through the cups.
	var is_east: bool = walker.at.x > _east
	var aisle: float = _east - AISLE_X if is_east else AISLE_X
	walker.way = [Vector2(aisle, walker.at.y), Vector2(aisle, YARD_Z if is_east else GATE_Z)]
	_leaving.append(walker)


## Brings a team to a hall, or none with -1.
func lead_team(source: int) -> void:
	_team_hall = source


## How many people want to stand in the hall of a source.
func set_demand(source: int, people: int) -> void:
	_wanted[source * 2] = int((people + 1) / 2.0)
	_wanted[source * 2 + 1] = int(people / 2.0)


## `seconds` that passed in the airport.
func walk(seconds: float) -> void:
	for line: int in _lines.size():
		while _lines[line].size() < mini(_wanted[line], 10):
			var pool: Array[Vector2i] = _pool_of(line)
			if pool.is_empty():
				break
			var place: Vector2i = pool.pop_front()
			_enter(line, place)
		for place: int in _lines[line].size():
			var walker: Walker = _lines[line][place]
			var is_east: bool = _desks[line].x > _east
			var behind: float = (place * GAP + 0.15) * (1.0 if is_east else -1.0)
			if walker.go(_desks[line] + Vector2(behind, 0.0), seconds):
				walker.turn(PI if is_east else 0.0, seconds)
			_show(walker)
	for index: int in range(_leaving.size() - 1, -1, -1):
		var walker: Walker = _leaving[index]
		var is_gone: bool = walker.follow(seconds)
		_show(walker)
		if is_gone:
			_groups[walker.look].set_instance_transform(walker.instance, HIDDEN)
			var pool: Array[Vector2i] = _free if walker.look < LOOKS else _free_players
			pool.append(Vector2i(walker.look, walker.instance))
			_leaving.remove_at(index)
	for walker: Walker in _strollers:
		if walker.follow(seconds):
			walker.rest -= seconds
			if walker.rest <= 0.0:
				walker.rest = randf_range(2.0, 14.0)
				walker.way.append(_spots[randi() % _spots.size()])
		_show(walker)


func _pool_of(line: int) -> Array[Vector2i]:
	return _free_players if int(line / 2.0) == _team_hall else _free


## Adds hidden figures of one look. Returns where they are.
func _add_people(model: String, count: int) -> Array[Vector2i]:
	var hidden: Array[Transform3D] = []
	var free: Array[Vector2i] = []
	for instance: int in count:
		hidden.append(HIDDEN)
		free.append(Vector2i(_groups.size(), instance))
	_groups.append(Prop.many(self, model, hidden))
	return free


func _enter(line: int, place: Vector2i) -> void:
	var start: Vector2 = Vector2(DOOR_X - _lines[line].size() * 0.4, _desks[line].y)
	if _desks[line].x > _east:
		start.x = _east - start.x
	var walker: Walker = Walker.create(place.x, place.y, start)
	_lines[line].append(walker)


func _show(walker: Walker) -> void:
	_groups[walker.look].set_instance_transform(walker.instance, walker.pose(_level_at(walker.at)))


func _level_at(spot: Vector2) -> float:
	return 0.0 if spot.x > _east else LEVEL
