class_name DeskLine
extends RefCounted
## The people in front of one desk. They come in by the door, move up when somebody is done, and
## whoever is done goes away through a passage. Nobody sets out before the way is free.

const GAP: float = 0.62
## Between the desk and the first of them.
const FIRST: float = 0.15
const LONGEST: int = 7
## Length of the stairs behind the desks.
const STAIRS: float = 0.8
## Rows of a hall on both sides of an opening that its two lines need.
const ROWS: int = 2
## Seconds from one moving up to the next one behind doing so, and between two who come in.
const RIPPLE: float = 0.12
const APART: float = 0.6
## Whoever could not go because somebody was in the way tries again after this.
const PATIENCE: float = 0.4
## More than so many bags behind, and people go without waiting for their picture.
const MOST_BEHIND: int = 8

var desk: Vector2 = Vector2.ZERO
## From the machine to the door.
var out: Vector2 = Vector2.LEFT
var door: Vector2 = Vector2.ZERO
## From the desk to where they vanish.
var way_out: PackedVector2Array = PackedVector2Array()
var level: float = 0.0
## How many shall stand here.
var wanted: int = 0
var people: Array[Figure] = []
var is_open: bool = true

var _figures: Figures
var _book: FloorBook
## Bags that went down whose owners still stand here.
var _behind: int = 0
var _next_entry: float = 0.0
var _next_exit: float = 0.0


static func create(figures: Figures, book: FloorBook) -> DeskLine:
	var line: DeskLine = DeskLine.new()
	line._figures = figures
	line._book = book
	return line


func place_of(index: int) -> Vector2:
	return desk + out * (FIRST + index * GAP)


## The ground that belongs to a line of full length.
func ground() -> Rect2:
	var line: Rect2 = Rect2(desk, Vector2.ZERO).expand(place_of(LONGEST))
	return line.grow_individual(0.5, 0.5, 0.5, 0.5)


## From the door to the place farthest from the desk.
func lane() -> Rect2:
	return Rect2(door, Vector2.ZERO).expand(place_of(LONGEST)).grow(0.5)


## A bag went down: its owner is done.
func serve() -> void:
	_behind = mini(_behind + 1, MOST_BEHIND)


## Lets people go and come. `next` finds somebody to come in.
func move_up(next: Callable) -> void:
	if people.is_empty():
		_behind = 0
	elif _behind > 0 and _figures.clock >= _next_exit:
		_next_exit = _figures.clock + PATIENCE
		if _let_go(people[0]):
			_behind -= 1
			people.pop_front()
			for index: int in people.size():
				_go(people[index], index, _figures.clock + index * RIPPLE)
	if people.size() < mini(wanted, LONGEST) and _figures.clock >= _next_entry:
		_let_in(next)


func _let_go(who: Figure) -> bool:
	var here: Vector2 = who.at(_figures.clock)
	if here.distance_to(place_of(0)) > GAP * 0.5:
		return false
	if not _book.take(who.get_instance_id(), here, way_out, _figures.clock):
		return false
	# Its case is on the belt now.
	who.has_case = false
	who.pose = Figure.Pose.STAND
	_figures.walk(who, way_out, _figures.clock, _go_down.bind(who))
	return true


## From the head of the stairs. The floor hides who has gone down.
func _go_down(who: Figure) -> void:
	who.pose = Figure.Pose.DOWN
	var below: PackedVector2Array = PackedVector2Array([way_out[-1] - out * STAIRS])
	_figures.walk(who, below, _figures.clock, _figures.give_back.bind(who))


func _let_in(next: Callable) -> void:
	_next_entry = _figures.clock + PATIENCE
	var place: int = _place_behind(people.size())
	if place > LONGEST:
		return
	var way: PackedVector2Array = PackedVector2Array([place_of(place)])
	var who: Figure = next.call()
	# Twins one behind the other look like a mistake.
	if who != null and not people.is_empty() and who.group == people[-1].group:
		_figures.give_back(who)
		who = next.call()
	if who == null:
		return
	if not _book.take(who.get_instance_id(), door, way, _figures.clock):
		_figures.give_back(who)
		return
	who.level = level
	who.place(door, -(-out).angle(), _figures.clock)
	people.append(who)
	_next_entry = _figures.clock + APART
	_go(who, people.size() - 1, _figures.clock)


## The place for number `index` now: behind the one the next ahead goes to, who may still be further
## back when the desk is quick.
func _place_behind(index: int) -> int:
	if index == 0:
		return 0
	var ahead: float = (people[index - 1].goal() - place_of(0)).dot(out) / GAP
	return maxi(index, roundi(ahead) + 1)


## To its place in the line. Whoever is still on the way to another one goes there first, and nobody
## sets out before the next one ahead.
func _go(who: Figure, index: int, start: float) -> void:
	if who.arrives() > _figures.clock:
		return
	var goal: Vector2 = place_of(_place_behind(index))
	if who.at(_figures.clock).distance_to(goal) < 0.01:
		return
	if index > 0:
		start = maxf(start, people[index - 1].sets_out())
	_figures.walk(who, PackedVector2Array([goal]), start, _go_on.bind(who))
	if index + 1 < people.size():
		_go(people[index + 1], index + 1, start + RIPPLE)


func _go_on(who: Figure) -> void:
	var index: int = people.find(who)
	if index >= 0:
		_go(who, index, _figures.clock)
