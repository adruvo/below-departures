class_name HallPeople
extends RefCounted
## People in one hall who are early. Some sit and read, sleep or knit, some stand together and talk,
## and now and then somebody gets up and goes somewhere else, around the furniture and past the
## lines.

## So many of all seats are taken in the morning, and somebody only gets up while so many would be.
const SEATED: float = 0.8
const LEAST_SEATED: float = 0.72
const SIT_SHORT: float = 40.0
const SIT_LONG: float = 170.0
const STAND_SHORT: float = 7.0
const STAND_LONG: float = 26.0
## Seconds until somebody who was in nobody's way tries again.
const PATIENCE: float = 0.7
const TRIES: int = 3
## How far people of a group stand from its middle.
const TOGETHER: float = 0.36
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]
## What somebody on a seat does, and what for. Twice means twice as often.
const PASTIMES: Array[Array] = [
	[Figure.Pose.READ, "people/newspaper"],
	[Figure.Pose.READ, "people/book"],
	[Figure.Pose.READ, "people/phone"],
	[Figure.Pose.READ, "people/phone"],
	[Figure.Pose.SLEEP, ""],
	[Figure.Pose.KNIT, "people/knitting"],
	[Figure.Pose.SIP, "people/coffee"],
	[Figure.Pose.SIT, ""],
	[Figure.Pose.SIT, ""],
]

var guests: Array[Figure] = []
var places: Array[HallPlace] = []

var _figures: Figures
var _book: FloorBook
var _grid: AStarGrid2D = AStarGrid2D.new()
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()
var _level: float = 0.0
## Here people only pass.
var _lanes: Array[Rect2] = []
var _where: Dictionary[Figure, HallPlace] = {}
var _seats: int = 0
var _seats_taken: int = 0


## `hall` is the floor they walk on, `taken` what stands on it.
static func create(
	figures: Figures, book: FloorBook, hall: Rect2i, taken: Array[Rect2], level: float
) -> HallPeople:
	var people: HallPeople = HallPeople.new()
	people._figures = figures
	people._book = book
	people._level = level
	people._chance.seed = hash(hall)
	people._grid.region = hall
	people._grid.offset = Vector2.ONE * 0.5
	people._grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	people._grid.update()
	for area: Rect2 in taken:
		people._fill(area)
	return people


## Seats can be reached from the field in front of them, or they stay empty.
func add_seats(seats: Array[HallPlace]) -> void:
	for seat: HallPlace in seats:
		var before: Vector2i = Vector2i((seat.at + seat.ahead() * HallPlace.TO_SEAT).floor())
		for field: Vector2i in [before, before + Vector2i(seat.ahead().round())]:
			if _is_free(field):
				seat.approach = field
				places.append(seat)
				_seats += 1
				break


## People come in this way: they may cross it, but nobody stands there.
func keep_lane(area: Rect2) -> void:
	_lanes.append(area)


## Around every one of `spots` one, two or three stand. They look at each other, or whoever is alone
## looks at the nearest wall of the hall.
func add_spots(spots: PackedVector2Array) -> void:
	for index: int in spots.size():
		var field: Vector2i = Vector2i(spots[index].floor())
		var free: Array[Vector2i] = []
		for side: Vector2i in SIDES:
			if _is_free(field + side):
				free.append(side)
		var is_in_lane: bool = _lanes.any(
			func(lane: Rect2) -> bool: return lane.grow(0.6).has_point(spots[index])
		)
		if not _is_free(field) or free.size() < 3 or is_in_lane:
			continue
		var together: int = [1, 2, 1, 3, 2][index % 5]
		var middle: Vector2 = Vector2(field) + Vector2(0.5, 0.5)
		_grid.set_point_solid(field)
		for one: int in together:
			var side: Vector2 = Vector2(free[(one + index) % free.size()])
			var place: HallPlace = HallPlace.spot(middle, -side.angle())
			if together > 1:
				place = HallPlace.spot(middle + side * TOGETHER, PI - side.angle(), together)
			place.approach = field + Vector2i(side)
			places.append(place)


## Somebody for every place that is taken in the morning: most of the seats, and `standing` more.
func fill(standing: int, next: Callable) -> void:
	_leave_out_what_is_shut_off()
	var seats: Array[HallPlace] = places.filter(func(one: HallPlace) -> bool: return one.is_seat)
	var spots: Array[HallPlace] = places.filter(
		func(one: HallPlace) -> bool: return not one.is_seat
	)
	for index: int in seats.size():
		if fposmod(index * 0.618, 1.0) < SEATED:
			var sitter: Figure = next.call(false)
			_put(sitter, seats[index])
	for index: int in mini(standing, spots.size()):
		var stander: Figure = next.call(spots[index].company == 1)
		_put(stander, spots[index])


## Places where one stands alone, for somebody who stays there all day, but no more than a third of
## them. Nobody else goes there, and the field in front is theirs too.
func set_aside(count: int) -> Array[HallPlace]:
	var lonely: Array[HallPlace] = places.filter(
		func(one: HallPlace) -> bool: return not one.is_seat and one.company == 1
	)
	lonely = lonely.slice(0, mini(count, int(lonely.size() / 3.0)))
	for one: HallPlace in lonely:
		_grid.set_point_solid(one.approach)
	places = places.filter(func(one: HallPlace) -> bool: return not lonely.has(one))
	return lonely


## Something new stands there. Whoever sat or walked there is somewhere else.
func keep_free(area: Rect2) -> void:
	if not _fill(area):
		return
	var is_lost: Callable = func(one: HallPlace) -> bool:
		return not _is_free(one.approach) or area.grow(0.3).has_point(one.at)
	var lost: Array[HallPlace] = places.filter(is_lost)
	places = places.filter(func(one: HallPlace) -> bool: return not lost.has(one))
	for guest: Figure in guests.duplicate():
		var place: HallPlace = _where[guest]
		if not lost.has(place) and guest.way.is_empty():
			continue
		_free_place(place)
		var empty: Array[HallPlace] = _empty_places(false)
		if empty.is_empty():
			guests.erase(guest)
			_figures.give_back(guest)
		else:
			_put(guest, empty[_chance.randi() % empty.size()])
	_seats = places.filter(func(one: HallPlace) -> bool: return one.is_seat).size()


## The fields from one to the other around everything. Empty when no way leads there.
func way_between(from: Vector2i, to: Vector2i) -> PackedVector2Array:
	if not _is_free(from) or not _is_free(to):
		return PackedVector2Array()
	return bends_of(_grid.get_point_path(from, to))


## 1 when nobody more could sit down, and 1 in a hall without seats.
func share_of_seats_taken() -> float:
	return _seats_taken / float(_seats) if _seats > 0 else 1.0


func _put(guest: Figure, place: HallPlace) -> void:
	if guest == null:
		return
	if not guests.has(guest):
		guests.append(guest)
	guest.level = _level
	guest.way.clear()
	guest.place(place.at, place.angle, _figures.clock)
	_take_place(guest, place)
	_arrive(guest)


func _take_place(guest: Figure, place: HallPlace) -> void:
	place.guest = guest
	_where[guest] = place
	_seats_taken += 1 if place.is_seat else 0


func _free_place(place: HallPlace) -> void:
	_where.erase(place.guest)
	place.guest = null
	_seats_taken -= 1 if place.is_seat else 0


## It is there, and stays for a while.
func _arrive(guest: Figure) -> void:
	var place: HallPlace = _where[guest]
	guest.way.clear()
	var does: Figure.Pose = Figure.Pose.STAND
	var seconds: float = _chance.randf_range(STAND_SHORT, STAND_LONG)
	if place.is_seat:
		var pastime: Array = PASTIMES[_chance.randi() % PASTIMES.size()]
		var thing: String = pastime[1]
		does = pastime[0]
		_give(guest, thing)
		seconds = _chance.randf_range(SIT_SHORT, SIT_LONG)
	elif place.company > 1:
		does = Figure.Pose.TALK
	elif guest.friend == null and _chance.randf() < 0.4:
		does = Figure.Pose.DRINK
		_give(guest, "people/coffee")
	guest.lift = place.lift
	guest.settle(place.angle, does, _figures.clock)
	_figures.show_figure(guest)
	_figures.call_later(guest, seconds, _get_up.bind(guest))


func _give(guest: Figure, thing: String) -> void:
	_figures.drop(guest)
	if not thing.is_empty():
		guest.held = _figures.take(thing)


## It goes to another place, if there is one it can reach without running into anybody.
func _get_up(guest: Figure) -> void:
	var from: HallPlace = _where[guest]
	var would_sit: float = (_seats_taken - 1) / float(maxi(_seats, 1))
	if not from.is_seat or would_sit >= LEAST_SEATED:
		var wants_seat: bool = share_of_seats_taken() < SEATED and guest.friend == null
		var empty: Array[HallPlace] = _empty_places(wants_seat and not from.is_seat)
		for attempt: int in mini(TRIES, empty.size()):
			var goal: HallPlace = empty[_chance.randi() % empty.size()]
			if _go(guest, from, goal):
				return
	_figures.call_later(guest, PATIENCE * _chance.randf_range(1.0, 3.0), _get_up.bind(guest))


func _go(guest: Figure, from: HallPlace, goal: HallPlace) -> bool:
	if guest.friend != null and goal.company > 1:
		return false
	var way: PackedVector2Array = way_between(from.approach, goal.approach)
	if way.is_empty():
		return false
	way.insert(0, from.before())
	way.append(goal.before())
	way.append(goal.at)
	var here: Vector2 = guest.at(_figures.clock)
	if not _book.take(guest.get_instance_id(), here, way, _figures.clock):
		return false
	_free_place(from)
	_take_place(guest, goal)
	_figures.drop(guest)
	guest.pose = Figure.Pose.STAND
	_figures.walk(guest, way, _figures.clock, _arrive.bind(guest))
	return true


func _empty_places(only_seats: bool) -> Array[HallPlace]:
	return places.filter(
		func(one: HallPlace) -> bool: return one.guest == null and (one.is_seat or not only_seats)
	)


## Only places that belong to the largest part of the floor count.
func _leave_out_what_is_shut_off() -> void:
	var known: Dictionary[Vector2i, int] = {}
	var sizes: Array[int] = []
	for y: int in range(_grid.region.position.y, _grid.region.end.y):
		for x: int in range(_grid.region.position.x, _grid.region.end.x):
			var start: Vector2i = Vector2i(x, y)
			if _is_free(start) and not known.has(start):
				sizes.append(_flood(start, sizes.size(), known))
	if sizes.is_empty():
		places.clear()
		return
	var largest: int = sizes.find(sizes.max())
	places = places.filter(
		func(one: HallPlace) -> bool: return known.get(one.approach, -1) == largest
	)
	_seats = places.filter(func(one: HallPlace) -> bool: return one.is_seat).size()


func _flood(start: Vector2i, number: int, known: Dictionary[Vector2i, int]) -> int:
	var todo: Array[Vector2i] = [start]
	known[start] = number
	var count: int = 0
	while not todo.is_empty():
		var field: Vector2i = todo.pop_back()
		count += 1
		for side: Vector2i in SIDES:
			if _is_free(field + side) and not known.has(field + side):
				known[field + side] = number
				todo.append(field + side)
	return count


## Where a way turns. In between it is straight, and one piece is enough.
static func bends_of(way: PackedVector2Array) -> PackedVector2Array:
	var bends: PackedVector2Array = PackedVector2Array()
	for index: int in way.size():
		var is_end: bool = index == 0 or index == way.size() - 1
		if is_end or way[index] - way[index - 1] != way[index + 1] - way[index]:
			bends.append(way[index])
	return bends


## Whether any of it was in this hall.
func _fill(area: Rect2) -> bool:
	var from: Vector2i = Vector2i(area.position.floor())
	var fields: Rect2i = Rect2i(from, Vector2i(area.end.ceil()) - from).intersection(_grid.region)
	if fields.has_area():
		_grid.fill_solid_region(fields)
	return fields.has_area()


func _is_free(field: Vector2i) -> bool:
	return _grid.is_in_boundsv(field) and not _grid.is_point_solid(field)
