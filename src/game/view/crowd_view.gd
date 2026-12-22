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
## Where things of a hall are, counted from the edge of the pit: the door, the desk, and from
## there the way along the line.
const DOOR_AWAY: float = 12.5
const DESK_AWAY: float = 2.2
const AISLE_AWAY: float = 0.7
const STAIRS: float = 1.2
const GATE_Z: float = -3.2
## Where people from an east side leave through the north wall of their yard.
const YARD_Z: float = 0.6
## In front of the cups, see CupView. Nobody strolls further north, or they would walk through them.
const CUPS_Z: float = 2.7
const STROLLERS: int = 14
## So often somebody looks for a way that leads through no landmark before staying where they are.
const TRIES: int = 6

var _groups: Array[MultiMesh] = []
var _free: Array[Vector2i] = []
var _free_players: Array[Vector2i] = []
## The hall where the team checks in now, -1 without one.
var _team_hall: int = -1
var _lines: Array[Array] = []
var _leaving: Array[Walker] = []
var _strollers: Array[Walker] = []
var _spots: PackedVector2Array = PackedVector2Array()
## Landmarks in the hall. Nobody strolls through them.
var _kept_free: Array[Rect2] = []
var _desks: PackedVector2Array = PackedVector2Array()
var _wanted: PackedInt32Array = PackedInt32Array()
## Per line: from the pit to its door.
var _ways_out: PackedVector2Array = PackedVector2Array()
## Size of the pit. Whoever is east or south of it stands at the level of the machine.
var _hall: Vector2 = Vector2.ZERO


func set_up(airport: Airport, look: AirportLook) -> void:
	_hall = Vector2(airport.size)
	for person: int in LOOKS:
		_free.append_array(_add_people("passenger_%d" % person, PER_LOOK))
	_free_players = _add_people("player", PLAYERS)
	_free.shuffle()
	for source: int in airport.source_count():
		var out: Vector2 = airport.outwards(source)
		var opening: Vector2 = Vector2(Floors.flat(airport.source_cell(source))) + Vector2(0.5, 0.5)
		# The edge of the pit, wherever on it this hall lies.
		var edge: Vector2 = opening + out * 0.5
		for side: float in [-1.0, 1.0]:
			var desk: Vector2 = edge + out * DESK_AWAY + out.orthogonal() * side * 1.1
			_desks.append(desk)
			_ways_out.append(out)
			var line: Array[Walker] = []
			_lines.append(line)
			_wanted.append(0)
			if airport.is_hatch(source) or airport.is_wing(source):
				continue
			var stand: Vector2 = desk - out * 0.9
			var node: MeshInstance3D = Prop.single(
				self, "desk", Vector3(stand.x, _level_at(desk), stand.y), rad_to_deg(-out.angle())
			)
			Prop.paint(node, look.color("desk"))
		if out == Vector2.LEFT:
			for step: int in 4:
				_spots.append(Vector2(-4.0 - step * 2.3, minf(edge.y + 2.7, airport.size.y - 0.8)))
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
	var aisle: Vector2 = _desks[line] + _ways_out[line] * AISLE_AWAY
	var last: Vector2 = Vector2(aisle.x, GATE_Z)
	if _ways_out[line] == Vector2.RIGHT:
		last.y = YARD_Z
	elif _ways_out[line] == Vector2.DOWN:
		# Behind the hall in the south there are stairs beside every desk.
		aisle += _ways_out[line].orthogonal() * (STAIRS if line % 2 == 1 else -STAIRS)
		last = aisle + _ways_out[line] * (DOOR_AWAY - DESK_AWAY)
	walker.way = [aisle, last]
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
			var out: Vector2 = _ways_out[line]
			if walker.go(_desks[line] + out * (place * GAP + 0.15), seconds):
				walker.turn(PI - out.angle(), seconds)
			_show(walker)
	for index: int in range(_leaving.size() - 1, -1, -1):
		var walker: Walker = _leaving[index]
		var is_gone: bool = walker.follow(seconds)
		_show(walker)
		if is_gone:
			_groups[walker.look].set_instance_transform(walker.instance, Prop.HIDDEN)
			var pool: Array[Vector2i] = _free if walker.look < LOOKS else _free_players
			pool.append(Vector2i(walker.look, walker.instance))
			_leaving.remove_at(index)
	for walker: Walker in _strollers:
		if walker.follow(seconds):
			walker.rest -= seconds
			if walker.rest <= 0.0:
				walker.rest = randf_range(2.0, 14.0)
				_stroll_on(walker)
		_show(walker)


## A landmark stands there now.
func keep_free(area: Rect2) -> void:
	_kept_free.append(area)
	var spots: PackedVector2Array = PackedVector2Array()
	for spot: Vector2 in _spots:
		if not area.has_point(spot):
			spots.append(spot)
	_spots = spots
	for walker: Walker in _strollers:
		walker.way.clear()
		if area.has_point(walker.at):
			walker.at = _spots[randi() % _spots.size()]


func _stroll_on(walker: Walker) -> void:
	for attempt: int in TRIES:
		var goal: Vector2 = _spots[randi() % _spots.size()]
		if _is_open(walker.at, goal):
			walker.way.append(goal)
			return


func _is_open(from: Vector2, to: Vector2) -> bool:
	for area: Rect2 in _kept_free:
		var block: AABB = AABB(
			Vector3(area.position.x, -1.0, area.position.y), Vector3(area.size.x, 2.0, area.size.y)
		)
		if block.intersects_segment(Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y)):
			return false
	return true


func _pool_of(line: int) -> Array[Vector2i]:
	return _free_players if int(line / 2.0) == _team_hall else _free


## Adds hidden figures of one look. Returns where they are.
func _add_people(model: String, count: int) -> Array[Vector2i]:
	var hidden: Array[Transform3D] = []
	var free: Array[Vector2i] = []
	for instance: int in count:
		hidden.append(Prop.HIDDEN)
		free.append(Vector2i(_groups.size(), instance))
	_groups.append(Prop.many(self, model, hidden))
	return free


func _enter(line: int, place: Vector2i) -> void:
	var away: float = DOOR_AWAY - DESK_AWAY + _lines[line].size() * 0.4
	var start: Vector2 = _desks[line] + _ways_out[line] * away
	var walker: Walker = Walker.create(place.x, place.y, start)
	_lines[line].append(walker)


func _show(walker: Walker) -> void:
	_groups[walker.look].set_instance_transform(walker.instance, walker.pose(_level_at(walker.at)))


func _level_at(spot: Vector2) -> float:
	return 0.0 if spot.x > _hall.x or spot.y > _hall.y else LEVEL
