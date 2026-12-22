class_name DecorView
extends Node3D
## What stands around in the player's own hall while there is room: furnished islands in the open
## (a lounge, a workshop, spare machines under covers), small groups between them and along the
## walls. They mean nothing to the rules and make way for every part: what is in the way goes,
## the rest stays where it is. New things come only with new land or a new night.
## An island with a place of its own (`at`) goes there first: that is what the first day looks like.

## One island and one group for so many free fields.
const FIELDS_PER_ISLAND: float = 74.0
const FIELDS_PER_GROUP: float = 88.0
const MOST_OF_A_KIND: int = 4
## Two islands of the same kind are at least so far apart.
const SAME_KIND: float = 28.0
## An island keeps this far from machines and walls, a group a little less.
const ISLAND_ROOM: int = 1
const GROUP_ROOM: int = 1
## Free fields between two of them.
const AISLE: int = 2
## Fields around a gate or a check-in belt that stay empty: the first belt goes there.
const DOORSTEP: int = 3
## Of the places for a group along a wall one in so many is used.
const ALONG_WALL: int = 3
const WALL_STEP: int = 4
const GROUP_SIZE: Vector2i = Vector2i(3, 2)
## Where the things of a group stand, in fields from its corner. Close, but never in line.
const GROUP_SPOTS: PackedVector2Array = [Vector2(0.75, 0.7), Vector2(1.9, 0.6), Vector2(1.25, 1.55)]


class Thing:
	var model: String
	var place: Transform3D
	## The fields it stands on.
	var fields: Rect2i
	## A carpet: people walk over it.
	var is_flat: bool = false


class Plot:
	var area: Rect2i
	## Number of the island in the look, or -1 for a group.
	var kind: int = -1


var _airport: Airport
var _look: AirportLook
## Where nothing is put by chance: zones painted for machines, the emblem, warm
## grates, and the way of the first belt.
var _kept_free: Array[Rect2i] = []
var _things: Array[Thing] = []
## Where islands and groups were put, with the things on them or without.
var _plots: Array[Plot] = []
## Fields with something on them.
var _taken: Dictionary[Vector2i, bool] = {}
## How many fields that are not free lie north and west of a field, one row and column more than
## the hall has.
var _blocked: PackedInt32Array = PackedInt32Array()


func set_up(airport: Airport, look: AirportLook) -> void:
	_airport = airport
	_look = look
	_kept_free = look.zones()
	_kept_free.append(Rect2i(GroundView.emblem_area(airport)))
	for grate: Array in airport.map.get("warm", []):
		_kept_free.append(Rect2i(Fields.area(grate)))
	if not airport.sim.machine_area().has_area():
		_kept_free.append_array(FirstWay.of(airport).legs())


## The machine changed: what is in its way goes.
func refresh() -> void:
	_count_blocked()
	var staying: Array[Thing] = _things.filter(
		func(thing: Thing) -> bool: return _is_clear(thing.fields)
	)
	if staying.size() < _things.size():
		_things = staying
		_draw()


## There is new land or a new night: the crew makes itself at home where there is room.
func furnish() -> void:
	refresh()
	_plots = _plots.filter(_is_in_use)
	var free: int = _airport.size.x * _airport.size.y - _blocked[-1]
	_put_islands(int(free / FIELDS_PER_ISLAND))
	_put_groups_along_walls()
	_put_groups(int(free / FIELDS_PER_GROUP))
	_draw()


func stands_on(cell: Vector2i) -> bool:
	return _taken.has(cell)


func _count_blocked() -> void:
	var free: PackedByteArray = _airport.sim.free_ground()
	var width: int = _airport.size.x + 1
	_blocked.resize(width * (_airport.size.y + 1))
	for y: int in _airport.size.y:
		var row: int = 0
		for x: int in _airport.size.x:
			row += 1 - free[y * _airport.size.x + x]
			_blocked[(y + 1) * width + x + 1] = _blocked[y * width + x + 1] + row


func _is_clear(fields: Rect2i) -> bool:
	if not Rect2i(Vector2i.ZERO, _airport.size).encloses(fields):
		return false
	var width: int = _airport.size.x + 1
	var from: Vector2i = fields.position
	var to: Vector2i = fields.end
	var inside: int = _blocked[to.y * width + to.x] - _blocked[from.y * width + to.x]
	return inside == _blocked[to.y * width + from.x] - _blocked[from.y * width + from.x]


func _is_in_use(plot: Plot) -> bool:
	return _things.any(func(thing: Thing) -> bool: return plot.area.encloses(thing.fields))


func _count_plots(is_group: bool) -> int:
	return _plots.filter(func(plot: Plot) -> bool: return (plot.kind == -1) == is_group).size()


func _add_plot(area: Rect2i, kind: int) -> void:
	var plot: Plot = Plot.new()
	plot.area = area
	plot.kind = kind
	_plots.append(plot)


func _is_near_its_kind(cell: Vector2i, kind: int) -> bool:
	for plot: Plot in _plots:
		if plot.kind == kind and plot.area.position.distance_to(cell) < SAME_KIND:
			return true
	return false


## Every kind of island once before any stands twice.
func _put_islands(most: int) -> void:
	var islands: Array = _look.islands()
	var used: PackedInt32Array = PackedInt32Array()
	used.resize(islands.size())
	_put_islands_in_place(islands, used)
	var cells: Array[Vector2i] = _shuffled()
	var count: int = _count_plots(false)
	for turn: int in MOST_OF_A_KIND:
		for cell: Vector2i in cells:
			for kind: int in islands.size():
				if count >= most:
					return
				if used[kind] > turn or _is_near_its_kind(cell, kind):
					continue
				var island: Dictionary = islands[kind]
				var plot: Rect2i = Rect2i(cell, Fields.cell(island, "size"))
				if _has_room(plot, ISLAND_ROOM):
					_add_plot(plot, kind)
					_furnish_island(island, plot)
					count += 1
					used[kind] += 1


## Those with a place of their own, as long as nothing else is there. `used` counts them by kind.
func _put_islands_in_place(islands: Array, used: PackedInt32Array) -> void:
	for kind: int in islands.size():
		var island: Dictionary = islands[kind]
		if not island.has("at"):
			continue
		var plot: Rect2i = Rect2i(Fields.cell(island, "at"), Fields.cell(island, "size"))
		if _is_clear(plot) and not _is_beside_plot(plot):
			_add_plot(plot, kind)
			_furnish_island(island, plot)
			used[kind] += 1


func _furnish_island(island: Dictionary, plot: Rect2i) -> void:
	for thing: Dictionary in Fields.list(island, "things"):
		var pair: Array = Fields.list(thing, "at")
		var x: float = pair[0]
		var z: float = pair[1]
		var size: float = Fields.number(thing, "size") if thing.has("size") else 1.0
		var at: Vector3 = Vector3(plot.position.x + x, 0.0, plot.position.y + z)
		var place: Transform3D = Prop.turned(at, Fields.number(thing, "turn"), size)
		_add(str(thing["model"]), place, thing.has("flat"))


func _put_groups(most: int) -> void:
	var count: int = _count_plots(true)
	for cell: Vector2i in _shuffled():
		if count >= most:
			return
		var plot: Rect2i = Rect2i(cell, GROUP_SIZE)
		if _has_room(plot, GROUP_ROOM):
			_put_group(plot, absi(hash(cell)))
			count += 1


func _put_groups_along_walls() -> void:
	for x: int in range(1, _airport.size.x - GROUP_SIZE.x, WALL_STEP):
		_put_at_wall(Rect2i(Vector2i(x, 0), GROUP_SIZE))
	for y: int in range(GROUP_SIZE.y + 1, _airport.size.y - GROUP_SIZE.y, WALL_STEP):
		_put_at_wall(Rect2i(Vector2i(0, y), GROUP_SIZE))


func _put_at_wall(plot: Rect2i) -> void:
	var roll: int = absi(hash(plot.position))
	if roll % ALONG_WALL != 0 and _has_room(plot, 0):
		_put_group(plot, roll)


func _put_group(plot: Rect2i, roll: int) -> void:
	_add_plot(plot, -1)
	for index: int in GROUP_SPOTS.size():
		var spot: Vector2 = Vector2(plot.position) + GROUP_SPOTS[index]
		var model: String = _look.decor[(int(roll / 13.0) + index) % _look.decor.size()]
		var turn: float = float(int(roll / 97.0) % 40 - 20 + index * 90)
		_add(model, Prop.turned(Vector3(spot.x, 0.0, spot.y), turn, 0.85), false)


func _add(model: String, place: Transform3D, is_flat: bool) -> void:
	var ground: Rect2 = Prop.footprint(model, place)
	var from: Vector2i = Vector2i(ground.position.floor())
	var thing: Thing = Thing.new()
	thing.model = model
	thing.place = place
	thing.fields = Rect2i(from, Vector2i(ground.end.ceil()) - from)
	thing.is_flat = is_flat
	if _is_clear(thing.fields):
		_things.append(thing)


## A plot with this much free ground around it, not before a door and not beside another plot.
func _has_room(plot: Rect2i, room: int) -> bool:
	if not _is_clear(plot.grow(room)):
		return false
	if _is_beside_plot(plot.grow(AISLE)):
		return false
	for kept: Rect2i in _kept_free:
		if kept.intersects(plot):
			return false
	for stand: int in _airport.stand_count():
		if plot.grow(DOORSTEP - 1).has_point(_airport.chute_cell(stand)):
			return false
	for source: int in _airport.source_count():
		if plot.grow(DOORSTEP - 1).has_point(_airport.source_cell(source)):
			return false
	return true


func _is_beside_plot(area: Rect2i) -> bool:
	return _plots.any(func(other: Plot) -> bool: return area.intersects(other.area))


## All fields in an order that looks like chance and is the same every time.
func _shuffled() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for index: int in _airport.size.x * _airport.size.y:
		cells.append(Vector2i(index % _airport.size.x, int(index / float(_airport.size.x))))
	cells.sort_custom(func(one: Vector2i, other: Vector2i) -> bool: return hash(one) < hash(other))
	return cells


func _draw() -> void:
	for child: Node in get_children():
		child.queue_free()
	_taken.clear()
	var places: Dictionary[String, Array] = {}
	for thing: Thing in _things:
		Prop.add_place(places, thing.model, thing.place)
		if thing.is_flat:
			continue
		for y: int in range(thing.fields.position.y, thing.fields.end.y):
			for x: int in range(thing.fields.position.x, thing.fields.end.x):
				_taken[Vector2i(x, y)] = true
	Prop.scatter(self, places)
