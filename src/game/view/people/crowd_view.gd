class_name CrowdView
extends ViewLayer
## Passengers in the halls: they walk in, stand at a desk until the belt takes their bag and walk on
## to the gates (`DeskLine`). How many there are follows the bags the simulation checks in.
## Others are
## early and sit or stand around (`HallPeople`).

const LEVEL: float = DayLight.LEVEL
## Ticks of the airport from one look at the flights to the next.
const LEAD_EVERY: int = 8
const LOOKS: int = 6
const CHILDREN: int = 3
## A football team, all in the same shirt.
const PLAYERS: int = 22
## Where things of a hall are, counted from the edge of the pit: the door, the desk, and from
## there the way along the line.
const DOOR_AWAY: float = 12.5
const DESK_AWAY: float = 2.2
## Between the two lines, from the desks to the middle of the rope.
const ROPE_AWAY: float = 2.6
const DESK_WIDTH: float = 0.7
## The gap between two desks is that far beside the middle, and behind it stairs go down.
const BETWEEN: float = 0.17
const STAIRS_AWAY: float = 0.46
## In front of the cups, see CupView. Nobody stands further north.
const CUPS_Z: float = 2.7
## So many stand around in a hall, more where it is long.
const STROLLERS: int = 12
const STROLLERS_PER_FIELD: float = 0.5
## Guests in the yard, for every field of it.
const GUESTS_PER_FIELD: float = 0.03
## Nobody who is early goes behind the desks.
const DESK_ROOM: int = 3
## Seconds that a football team is there before its first bag, and after it.
const TEAM_EARLY: float = 9.0
const TEAM_STAYS: float = 14.0
## Every so many of those who stand around have a child or a dog with them.
const COMPANION: int = 3
const FAMILY: int = 6
const SMALL: float = 0.68
## What people hold, and how many of each there are.
const THINGS: Dictionary[String, int] = {
	"people/newspaper": 14,
	"people/book": 14,
	"people/phone": 24,
	"people/knitting": 12,
	"people/coffee": 24,
	"people/dog": 6,
}

var lines: Array[DeskLine] = []
## One for the hall upstairs, one for a hall in the south, one for the yard in the open.
var halls: Array[HallPeople] = []
var figures: Figures
var stage: ViewStage

var _airport: Airport
var _book: FloorBook = FloorBook.new()
## The hall where the team checks in now, -1 without one.
var _team_hall: int = -1
var _takes: int = 0
var _families: int = 0
var _companion: Dictionary = {}
## How far from the pit the doors of the south side are.
var _south_door: float = DOOR_AWAY
## Size of the pit. Whoever is east or south of it stands at the level of the machine.
var _pit: Vector2 = Vector2.ZERO
var _court: Rect2 = Rect2()
var _beats: int = 0


func set_up(shown: ViewStage) -> void:
	stage = shown
	_airport = stage.airport
	stage.landmark_built.connect(_keep_free)
	var look: AirportLook = stage.look
	_pit = Vector2(_airport.size)
	_court = _airport.court()
	var concourse: float = 0.0
	if look.has_group("concourse"):
		concourse = look.number("hall", "concourse", 0.0)
		_south_door = concourse - 0.6
	figures = Figures.inside(
		AABB(Vector3(-15.0, -0.5, -1.0), Vector3(_pit.x + 30.0, 9.0, _pit.y + 18.0))
	)
	add_child(figures)
	figures.look_at_board(Vector2(HallBoardView.AT.x, HallBoardView.AT.z))
	var stairs: Array[Transform3D] = []
	var ropes: Array[Transform3D] = []
	for source: int in _airport.source_count():
		_open_hall(look, source, stairs, ropes)
	Prop.many(self, "people/stairs_down", stairs, look.color("desk"))
	Prop.many(self, "people/rope", ropes, look.color("desk"))
	_invite(concourse)


## Everybody who is early, in all the halls there are.
func _invite(concourse: float) -> void:
	var size: Vector2i = _airport.size
	var upstairs: Rect2i = Rect2i(-int(DOOR_AWAY), 1, int(DOOR_AWAY) - DESK_ROOM, size.y - 1)
	var standing: Array[int] = [maxi(STROLLERS, int(_pit.y * STROLLERS_PER_FIELD))]
	halls.append(_hall(upstairs, stage.taken_upstairs, LEVEL, stage.seats_upstairs))
	halls[0].add_spots(_spots_in(Rect2(-12.0, CUPS_Z, 8.6, size.y - CUPS_Z - 0.6), 3.3))
	if concourse > 0.0:
		var south: Rect2i = Rect2i(0, size.y + DESK_ROOM, size.x, int(concourse) - DESK_ROOM)
		halls.append(_hall(south, stage.taken_south, 0.0, stage.seats_south))
		halls[1].add_spots(_spots_in(Rect2(south).grow(-0.6), 4.2))
		standing.append(int(_pit.x * STROLLERS_PER_FIELD * 0.5))
	if _court.has_area():
		var things: Array[Rect2] = []
		var seats: Array[HallPlace] = []
		for thing: Dictionary in CourtView.things_now(stage):
			things.append(SceneryView.area_of(thing, 0.0))
			seats.append_array(Seats.of(str(thing["model"]), SceneryView.place_of(thing, 0.0)))
		var garden: Rect2i = Rect2i(_court.grow(-1.0))
		halls.append(_hall(garden, things, CourtView.LEVEL, seats))
		halls[-1].add_spots(_spots_in(_court.grow(-2.0), 4.0))
		standing.append(int(_court.get_area() * GUESTS_PER_FIELD))
	_make_room_for(standing)
	for index: int in halls.size():
		halls[index].fill(standing[index], _next_guest)


func _hall(
	floor_of_it: Rect2i, taken: Array[Rect2], level: float, seats: Array[HallPlace]
) -> HallPeople:
	var hall: HallPeople = HallPeople.create(figures, _book, floor_of_it, taken, level)
	for line: DeskLine in lines:
		if line.is_open and line.level == level:
			hall.keep_free(line.ground())
	hall.add_seats(seats)
	for line: DeskLine in lines:
		if line.is_open and line.level == level:
			hall.keep_lane(line.lane())
	return hall


## As many figures as will ever be needed at once, a few more in one look than in another.
func _make_room_for(standing: Array[int]) -> void:
	var most: int = 0
	for index: int in halls.size():
		most += halls[index].places.size()
	for line: DeskLine in lines:
		most += DeskLine.LONGEST + 2 if line.is_open else 0
	most = mini(most, 420)
	for person: int in LOOKS:
		figures.add_model("passenger_%d" % person, ceili(most / float(LOOKS)) + 2)
	figures.add_model("player", PLAYERS)
	var families: int = 0
	for count: int in standing:
		families += count
	for index: int in CHILDREN:
		figures.add_model("people/child_%d" % index, ceili(families / float(FAMILY)))
	for thing: String in THINGS:
		figures.add_model(thing, THINGS[thing])
	for find: Dictionary in stage.look.finds():
		if str(find["find"]) != "companion" or not _comes_today(find):
			continue
		_companion = find
		figures.add_model(str(find["model"]), 1)


## `every` so many days, 1 is always.
func _comes_today(find: Dictionary) -> bool:
	var every: int = Fields.whole(find, "every") if find.has("every") else 1
	return Fields.whole(_airport.sim.books(), "day") % every == 0


## Desks and lines of one opening.
func _open_hall(
	look: AirportLook, source: int, stairs: Array[Transform3D], ropes: Array[Transform3D]
) -> void:
	var out: Vector2 = _airport.outwards(source)
	var opening: Vector2 = Vector2(Floors.flat(_airport.source_cell(source))) + Vector2(0.5, 0.5)
	# The edge of the pit, wherever on it this hall lies.
	var edge: Vector2 = opening + out * 0.5
	if not _airport.is_hatch(source) and not _airport.is_wing(source):
		var behind: Vector2 = edge + out * STAIRS_AWAY - out.orthogonal() * BETWEEN
		var frame: Vector3 = Vector3(behind.x, _level_at(behind + out), behind.y)
		stairs.append(Prop.turned(frame, rad_to_deg(-out.angle())))
		var beside: Vector2 = edge + out * (DESK_AWAY + ROPE_AWAY)
		var rope: Vector3 = Vector3(beside.x, frame.y, beside.y)
		ropes.append(Prop.turned(rope, rad_to_deg(-out.angle())))
	for side: float in [-1.0, 1.0]:
		var line: DeskLine = DeskLine.create(figures, _book)
		line.out = out
		line.desk = edge + out * DESK_AWAY + out.orthogonal() * side * 1.1
		line.level = _level_at(line.desk)
		line.door = line.desk + out * (_door_away(out) - DESK_AWAY)
		line.way_out = _way_out(line, side)
		line.is_open = not _airport.is_hatch(source) and not _airport.is_wing(source)
		line.is_open = line.is_open and not _is_taken(line.desk)
		lines.append(line)
		if not line.is_open:
			continue
		var stand: Vector2 = line.desk - out * 0.9
		var node: MeshInstance3D = Prop.single(
			self, "desk", Vector3(stand.x, line.level, stand.y), rad_to_deg(-out.angle())
		)
		Prop.paint(node, look.color("desk"))


## Two openings may be so near to each other that there is room for three desks only.
func _is_taken(desk: Vector2) -> bool:
	return lines.any(
		func(other: DeskLine) -> bool:
			return other.is_open and other.desk.distance_to(desk) < DESK_WIDTH
	)


func _door_away(out: Vector2) -> float:
	return _south_door if out == Vector2.DOWN else DOOR_AWAY


## From the first place of a line between the two desks to the head of the stairs behind them.
func _way_out(line: DeskLine, side: float) -> PackedVector2Array:
	var gap: Vector2 = line.desk - line.out.orthogonal() * (side * 1.1 + BETWEEN)
	return PackedVector2Array(
		[gap - line.out * 0.1, gap - line.out * (DESK_AWAY - STAIRS_AWAY - DeskLine.STAIRS * 0.5)]
	)


func beat(motions: PackedInt32Array) -> void:
	for index: int in range(0, motions.size(), 3):
		if motions[index + 2] != 0:
			continue
		var cell: Vector2i = Vector2i(motions[index], motions[index + 1])
		for source: int in _airport.source_count():
			if _airport.source_cell(source) == cell:
				_serve(source)
	_beats += 1
	if _beats >= LEAD_EVERY:
		_beats = 0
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
		var first: DeskLine = lines[source * 2]
		var second: DeskLine = lines[source * 2 + 1]
		var share: float = 0.5 if first.is_open and second.is_open else 1.0
		first.wanted = ceili(people[source] * share)
		second.wanted = floori(people[source] * share)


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


## One bag of this hall went down: the first passenger of the longer line is done.
func _serve(source: int) -> void:
	var line: DeskLine = lines[source * 2]
	if not line.is_open or lines[source * 2 + 1].people.size() > line.people.size():
		line = lines[source * 2 + 1]
	line.serve()


func move(moment: ViewMoment) -> void:
	if moment.seconds <= 0.0:
		return
	figures.pass_time(moment.seconds)
	_book.pass_to(figures.clock)
	for index: int in lines.size():
		if lines[index].is_open:
			var is_team: bool = int(index / 2.0) == _team_hall
			lines[index].move_up(_next_player if is_team else _next_passenger)


## A landmark stands there now: everybody walks around it.
func _keep_free(things: Array) -> void:
	for area: Rect2 in stage.areas_of(things):
		for hall: HallPeople in halls:
			hall.keep_free(area)


func _next_passenger() -> Figure:
	for attempt: int in LOOKS:
		_takes += 1
		var figure: Figure = figures.take("passenger_%d" % (_takes * 5 % LOOKS))
		if figure != null:
			return figure
	return null


func _next_player() -> Figure:
	return figures.take("player")


## Somebody who is early. Now and then a child or a dog comes along.
func _next_guest(is_alone: bool) -> Figure:
	var guest: Figure = _next_passenger()
	if guest == null or not is_alone:
		return guest
	_families += 1
	if _families == COMPANION and not _companion.is_empty():
		_bring_companion(guest)
		return guest
	if _families % FAMILY == 1:
		guest.friend = figures.take("people/dog")
	elif _families % FAMILY == 4:
		guest.friend = figures.take("people/child_%d" % (_families % CHILDREN))
	if guest.friend != null:
		var is_dog: bool = _families % FAMILY == 1
		guest.friend.pose = Figure.Pose.DOG if is_dog else Figure.Pose.STAND
		guest.friend.size = 1.0 if is_dog else SMALL
		guest.friend_away = Vector2(0.05, -0.42)
	return guest


## One guest of the day has something with them that only this airport knows.
func _bring_companion(guest: Figure) -> void:
	guest.friend = figures.take(str(_companion["model"]))
	if guest.friend == null:
		return
	var away: Array = Fields.list(_companion, "away")
	var ahead: float = away[0]
	var aside: float = away[1]
	guest.friend_away = Vector2(ahead, aside)
	guest.friend.pose = Figure.Pose.DOG if _companion.has("walks") else Figure.Pose.STAND
	guest.friend.size = Fields.number(_companion, "size") if _companion.has("size") else 1.0


## All over an area, `apart` fields from each other, but not in rows.
static func _spots_in(area: Rect2, apart: float) -> PackedVector2Array:
	var spots: PackedVector2Array = PackedVector2Array()
	for index: int in int(area.get_area() / (apart * apart)) * 2:
		var share: Vector2 = Vector2(fposmod(index * 0.7549, 1.0), fposmod(index * 0.5698, 1.0))
		var spot: Vector2 = area.position + share * area.size
		var is_near: Callable = func(other: Vector2) -> bool:
			return other.distance_to(spot) < apart * 0.62
		if not Array(spots).any(is_near):
			spots.append(spot)
	return spots


func _level_at(spot: Vector2) -> float:
	if _court.has_point(spot):
		return CourtView.LEVEL
	return 0.0 if spot.x > _pit.x or spot.y > _pit.y else LEVEL
