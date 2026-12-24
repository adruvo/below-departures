class_name GooseWalk
extends ViewLayer
## A goose leads her young over the apron at noon, looks at the planes for a moment and goes home.
## The road in the west is booked for her, so every vehicle waits.

const GOOSE: String = "finds/goose"
const YOUNG: String = "finds/duckling"
const FAMILY: int = 4
## West of the road, and beside the first stand.
const HOME: Vector2 = Vector2(-4.2, -8.2)
const GOAL: Vector2 = Vector2(1.6, -7.8)
## Seconds between two of them, and how long they stay.
const APART: float = 0.42
const STAY: float = 4.0
const NOON: float = 12.0 * 60.0
## The road and a little beside it, x from and to.
const ROAD: Vector2 = Vector2(-2.0, 0.0)
const SMALL: float = 0.6

var told: Dictionary = {}

var _airport: Airport
var _figures: Figures
var _birds: Array[Figure] = []
## The day she has walked on already.
var _is_done: bool = false


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	_figures = Figures.inside(
		AABB(Vector3(-8.0, RampPlaces.LEVEL - 0.5, -12.0), Vector3(16.0, 3.0, 9.0))
	)
	add_child(_figures)
	_figures.add_model(GOOSE, 1)
	_figures.add_model(YOUNG, FAMILY)
	_birds.append(_figures.take(GOOSE))
	for index: int in FAMILY:
		_birds.append(_figures.take(YOUNG))
		_birds[-1].size = SMALL
	for bird: Figure in _birds:
		bird.level = RampPlaces.LEVEL
		bird.pose = Figure.Pose.DOG
	_send_home()


## Seconds of the airport at which she sets out.
static func starts(airport: Airport) -> float:
	return FindsView.seconds_at(airport, NOON)


## When the road belongs to her: from and until, on the way there and on the way back.
static func crossings(airport: Airport) -> Array[Vector2]:
	var start: float = starts(airport)
	var far: float = HOME.distance_to(GOAL)
	var before: float = (ROAD.x - HOME.x) / Figure.SPEED
	var after: float = (ROAD.y - HOME.x) / Figure.SPEED + APART * FAMILY
	var back: float = start + far / Figure.SPEED + APART * FAMILY + STAY
	var there: Vector2 = Vector2(start + before - 1.0, start + after + 1.0)
	var home: Vector2 = Vector2(
		back + (GOAL.x - ROAD.y) / Figure.SPEED - 1.0,
		back + (GOAL.x - ROAD.x) / Figure.SPEED + APART * FAMILY + 1.0
	)
	return [there, home]


func handle(event: Dictionary) -> void:
	if event["type"] == "day_started":
		_is_done = false
		_send_home()


func move(moment: ViewMoment) -> void:
	if moment.seconds <= 0.0:
		return
	_figures.pass_time(moment.seconds)
	if _is_done or not _airport.is_day():
		return
	var late: float = _airport.now() - starts(_airport)
	if late < 0.0:
		return
	_is_done = true
	# Somebody who comes back to a later hour has missed her.
	if late > 1.0:
		return
	for index: int in _birds.size():
		var beside: Vector2 = Vector2(-0.45 * index, 0.3 if index % 2 == 1 else -0.1)
		var goal: PackedVector2Array = [GOAL + beside]
		var start: float = _figures.clock + APART * index
		_figures.walk(_birds[index], goal, start, _look_around.bind(_birds[index]))


func _look_around(bird: Figure) -> void:
	var home: PackedVector2Array = [HOME]
	_figures.call_later(bird, STAY, func() -> void: _figures.walk(bird, home, _figures.clock))


func _send_home() -> void:
	for bird: Figure in _birds:
		bird.place(HOME, 0.0, _figures.clock)
		_figures.show_figure(bird)
