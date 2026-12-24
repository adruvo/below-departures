class_name CrowdView
extends ViewLayer
## Passengers in the terminal: they walk in, stand at a desk until the belt takes their bag and
## walk on to the gates. How many there are follows the bags the simulation checks in. Others are
## early and stroll through the hall, see Strollers.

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
## So many stroll in a hall, more where it is long.
const STROLLERS: int = 14
## Guests in the yard, for every field of it.
const GUESTS_PER_FIELD: float = 0.03
const STROLLERS_PER_FIELD: float = 0.55
## Nobody walks behind the desks.
const DESK_ROOM: int = 3
## Seconds that a football team is there before its first bag, and after it.
const TEAM_EARLY: float = 9.0
const TEAM_STAYS: float = 14.0

var _stage: ViewStage
var _airport: Airport
var _groups: Array[MultiMesh] = []
var _free: Array[Vector2i] = []
var _free_players: Array[Vector2i] = []
## The hall where the team checks in now, -1 without one.
var _team_hall: int = -1
var _lines: Array[Array] = []
var _leaving: Array[Walker] = []
## One for the hall upstairs, one for a hall in the south, one for the yard in the open.
var _strollers: Array[Strollers] = []
var _desks: PackedVector2Array = PackedVector2Array()
var _wanted: PackedInt32Array = PackedInt32Array()
## Per line: from the pit to its door.
var _ways_out: PackedVector2Array = PackedVector2Array()
## How far from the pit the doors of the south side are.
var _south_door: float = DOOR_AWAY
## Size of the pit. Whoever is east or south of it stands at the level of the machine.
var _hall: Vector2 = Vector2.ZERO
var _court: Rect2 = Rect2()


func set_up(stage: ViewStage) -> void:
	_stage = stage
	_airport = stage.airport
	stage.landmark_built.connect(_keep_free)
	var airport: Airport = stage.airport
	var look: AirportLook = stage.look
	_hall = Vector2(airport.size)
	_court = airport.court()
	var early_outside: int = int(_court.get_area() * GUESTS_PER_FIELD)
	var concourse: float = 0.0
	if look.has_group("concourse"):
		concourse = look.number("hall", "concourse", 0.0)
		_south_door = concourse - 0.6
	var early: int = maxi(STROLLERS, int(_hall.y * STROLLERS_PER_FIELD))
	var early_south: int = int(_hall.x * STROLLERS_PER_FIELD * 0.5) if concourse > 0.0 else 0
	var more: int = ceili((early + early_south + early_outside - STROLLERS) / float(LOOKS))
	for person: int in LOOKS:
		_free.append_array(_add_people("passenger_%d" % person, PER_LOOK + more))
	_free_players = _add_people("player", PLAYERS)
	_free.shuffle()
	var spots: PackedVector2Array = _spots_upstairs(airport)
	for source: int in airport.source_count():
		_open_hall(airport, look, source)
	var floor_of_it: Rect2i = Rect2i(int(DOOR_X), 1, int(-DOOR_X) - DESK_ROOM, airport.size.y - 1)
	_send_strollers(Strollers.create(floor_of_it, spots, stage.taken_upstairs), early)
	if concourse > 0.0:
		var strip: Rect2i = Rect2i(
			0, airport.size.y + DESK_ROOM, airport.size.x, int(concourse) - DESK_ROOM
		)
		_send_strollers(
			Strollers.create(strip, PackedVector2Array(), stage.taken_south), early_south
		)
	if _court.has_area():
		var plants: Array[Rect2] = []
		for thing: Dictionary in look.things_in_court():
			plants.append(SceneryView.area_of(thing, 0.0))
		var garden: Rect2i = Rect2i(_court.grow(-1.0))
		_send_strollers(Strollers.create(garden, _spots_outside(), plants), early_outside)


## Desks and lines of one opening.
func _open_hall(airport: Airport, look: AirportLook, source: int) -> void:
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


## Between the lines, along the windows and in the north.
func _spots_upstairs(airport: Airport) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for source: int in airport.source_count():
		if airport.outwards(source) == Vector2.LEFT:
			var z: float = Floors.flat(airport.source_cell(source)).y + 3.2
			for step: int in 4:
				spots.append(Vector2(-4.0 - step * 2.3, minf(z, airport.size.y - 0.8)))
	for step: int in int(airport.size.y / 2.6):
		spots.append(Vector2(DOOR_X + 0.6 + (step % 3) * 0.7, CUPS_Z + step * 2.4))
		spots.append(Vector2(-3.8 - (step % 4) * 1.5, CUPS_Z + (step % 2) * 0.5))
	return spots


## All over the yard. Whatever is built there later takes some of them away.
func _spots_outside() -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for index: int in int(_court.get_area() * GUESTS_PER_FIELD * 4.0):
		var share: Vector2 = Vector2(fposmod(index * 0.7549, 1.0), fposmod(index * 0.5698, 1.0))
		spots.append(_court.grow(-2.0).position + share * _court.grow(-2.0).size)
	return spots


func _send_strollers(people: Strollers, count: int) -> void:
	for person: int in count:
		var place: Vector2i = _free.pop_front()
		people.add(place.x, place.y)
	_strollers.append(people)


func beat(motions: PackedInt32Array) -> void:
	for index: int in range(0, motions.size(), 3):
		if motions[index + 2] != 0:
			continue
		var cell: Vector2i = Vector2i(motions[index], motions[index + 1])
		for source: int in _airport.source_count():
			if _airport.source_cell(source) == cell:
				_serve(source)
	_lead()


func rebuild() -> void:
	_lead()


## People come in while their flight checks in, and more of them when the belt is full.
func _lead() -> void:
	var people: PackedInt32Array = PackedInt32Array()
	people.resize(_airport.source_count())
	if _airport.is_day():
		var waiting: PackedInt32Array = _airport.sim.queues()
		for source: int in people.size():
			people[source] = waiting[source] * 2
		_lead_team(people)
		for flight: Dictionary in _airport.flights():
			var left: int = Fields.whole(flight, "planned") - Fields.whole(flight, "checked_in")
			if left <= 0:
				continue
			var definition: Dictionary = _airport.flight_defs[Fields.whole(flight, "id")]
			var first: float = Fields.list(definition, "checkin")[0]
			var hall: int = Fields.whole(definition, "source")
			if _airport.now() > first - 8.0 and not _airport.is_hatch(hall):
				people[hall] += mini(left, 7)
	for source: int in people.size():
		_set_demand(source, people[source])


## A team stands in line before its bags come down.
func _lead_team(people: PackedInt32Array) -> void:
	var news: Dictionary = _airport.sim.trouble()
	var hall: int = -1
	if news.get("what") == "team":
		var from: float = Fields.number(news, "at") / Airport.TICKS_PER_SECOND
		if _airport.now() > from - TEAM_EARLY and _airport.now() < from + TEAM_STAYS:
			hall = Fields.whole(_airport.flight_defs[Fields.whole(news, "flight")], "source")
			people[hall] = PLAYERS
	_team_hall = hall


## One bag of this hall went down: the first passenger is done.
func _serve(source: int) -> void:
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
		last = aisle + _ways_out[line] * (_south_door - DESK_AWAY - AISLE_AWAY)
	walker.way = [aisle, last]
	_leaving.append(walker)


## How many people want to stand in the hall of a source.
func _set_demand(source: int, people: int) -> void:
	_wanted[source * 2] = int((people + 1) / 2.0)
	_wanted[source * 2 + 1] = int(people / 2.0)


func move(moment: ViewMoment) -> void:
	var seconds: float = moment.seconds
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
	for people: Strollers in _strollers:
		people.walk(seconds)
		for walker: Walker in people.walkers:
			_show(walker)


## A landmark stands there now: everybody walks around it.
func _keep_free(things: Array) -> void:
	for area: Rect2 in _stage.areas_of(things):
		for people: Strollers in _strollers:
			people.keep_free(area)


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
	var door: float = _south_door if _ways_out[line] == Vector2.DOWN else DOOR_AWAY
	var away: float = door - DESK_AWAY + _lines[line].size() * 0.4
	var start: Vector2 = _desks[line] + _ways_out[line] * away
	var walker: Walker = Walker.create(place.x, place.y, start)
	_lines[line].append(walker)


func _show(walker: Walker) -> void:
	_groups[walker.look].set_instance_transform(walker.instance, walker.pose(_level_at(walker.at)))


func _level_at(spot: Vector2) -> float:
	if _court.has_point(spot):
		return CourtView.LEVEL
	return 0.0 if spot.x > _hall.x or spot.y > _hall.y else LEVEL
