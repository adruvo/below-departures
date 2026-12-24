class_name StandLife
extends Node3D
## The corner beside every gate, and the two who work there. No stand looks like the next one:
## here is a bench with a break, there somebody sweeps, mends or chats, one is empty. The
## loadmaster goes to the loader before a plane comes and waves after it when every bag is on board.

enum Nook { BENCH, BROOM, STORES, TOOLS, EMPTY, TALK }

## Things stand between the loader and the stairs of the next gate, one behind the other to the
## north of this line. East edge, first edge and size of that ground, from the column of the gate.
const EAST: float = -2.24
const SOUTH: float = -3.95
const ROOM: Vector2 = Vector2(1.0, 1.4)
const APART: float = 0.12
## The two of them are between the things and the road.
const HOME: Vector2 = Vector2(-2.7, -3.05)
const OTHER: Vector2 = Vector2(-2.72, -3.65)
## The foot of the loader, and where he looks there: to the cargo door.
const POST: Vector2 = Vector2(-2.2, -3.3)
const POST_LOOKS: float = 1.1
const NORTH: float = PI * 0.5
## Seconds before a plane stands that he goes, and after its push back that he stays to wave.
const EARLY: float = 7.0
const LATE: float = 3.0
const LOOKS: int = 3
const MASTER: String = "loadmaster"
const HANDS: Array[String] = ["people/broom", "people/spanner", "people/coffee", "people/newspaper"]

var _airport: Airport
var _look: AirportLook
var _things: SceneryView
var _figures: Figures
var _masters: Array[Figure] = []
var _homes: Array[HallPlace] = []
## What each loadmaster does now.
var _does: PackedInt32Array = PackedInt32Array()
var _built: PackedByteArray = PackedByteArray()


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	_look = stage.look


## Which corner a stand has. Neighbors never have the same, and every airport begins with another.
static func nook_of(airport: String, stand: int) -> Nook:
	return posmod(hash(airport) + stand, Nook.size()) as Nook


## What stands in the corner of a gate at `column`, as things of a look. They leave the rest free.
static func things_of(nook: Nook, look: AirportLook, column: float, stand: int) -> Array:
	match nook:
		Nook.BENCH:
			var seats: Array[HallPlace] = Seats.of(look.word("bench"), Transform3D.IDENTITY)
			return _row([look.word("bench")], column, 0.0 if seats.is_empty() else -seats[0].angle)
		Nook.BROOM:
			return _row(["bin"], column, NORTH)
		Nook.TOOLS:
			return _row(["reel", "tool_cart"], column, NORTH)
		Nook.TALK:
			return _row(["pallet"], column, NORTH)
		Nook.STORES:
			var small: Array[String] = []
			for index: int in look.decor.size():
				var model: String = look.decor[(index + stand) % look.decor.size()]
				if _fits(model) and not small.has(model):
					small.append(model)
			return _row(small.slice(0, 2), column, NORTH)
	return []


func show_built(built: PackedByteArray) -> void:
	if built == _built:
		return
	_built = built.duplicate()
	for part: Node3D in [_things, _figures]:
		if part != null:
			part.queue_free()
	var stands: int = built.size()
	var reach: AABB = AABB(
		Vector3(-6.0, RampPlaces.LEVEL - 0.5, -8.0), Vector3(_airport.size.x + 12.0, 3.0, 9.0)
	)
	_figures = Figures.inside(reach)
	add_child(_figures)
	_figures.add_model(MASTER, stands)
	for look: int in LOOKS:
		_figures.add_model("worker_%d" % look, stands)
	for thing: String in HANDS:
		_figures.add_model(thing, stands * 2)
	_masters.clear()
	_homes.clear()
	_does.resize(stands)
	_does.fill(Figure.Pose.STAND)
	var things: Array = []
	for stand: int in stands:
		_masters.append(null)
		_homes.append(null)
		if built[stand] == 1:
			things.append_array(_furnish(stand))
	_things = SceneryView.of(things, 0.0)
	add_child(_things)


## What the loadmaster of a stand has to do for the plane that is there now or comes next.
func serve(course: PlaneCourse, is_full: bool, now: float) -> void:
	var wanted: Figure.Pose = Figure.Pose.STAND
	if now > course.parked_from() - EARLY and now < course.push:
		wanted = Figure.Pose.CARRY
	elif now >= course.push and now < course.push + LATE:
		wanted = Figure.Pose.WAVE if is_full else Figure.Pose.CARRY
	_send(course.stand, wanted)


## No plane here for a while.
func rest(stand: int) -> void:
	_send(stand, Figure.Pose.STAND)


func pass_time(seconds: float) -> void:
	if seconds > 0.0:
		_figures.pass_time(seconds)


## Whether the loadmaster of a stand is there now.
func is_at(stand: int, spot: Vector2) -> bool:
	return _masters[stand].at(_figures.clock).distance_to(spot) < 0.05


func pose_of(stand: int) -> Figure.Pose:
	return _masters[stand].pose


func _furnish(stand: int) -> Array:
	var column: float = RampPlaces.column(_airport.chute_cell(stand))
	var nook: Nook = nook_of(_airport.id, stand)
	var things: Array = things_of(nook, _look, column, stand)
	var gate: Vector2 = Vector2(column, 0.0)
	var home: HallPlace = HallPlace.spot(gate + HOME, NORTH)
	var other: HallPlace = null
	var does: Figure.Pose = Figure.Pose.STAND
	var thing: String = ""
	match nook:
		Nook.BENCH:
			var seats: Array[HallPlace] = []
			for bench: Dictionary in things:
				seats = Seats.of(_look.word("bench"), SceneryView.place_of(bench, 0.0))
			if not seats.is_empty():
				home = seats[0]
			if seats.size() > 1:
				other = seats[1]
				does = Figure.Pose.READ
				thing = "people/newspaper"
		Nook.BROOM:
			other = HallPlace.spot(gate + OTHER, PI)
			does = Figure.Pose.SWEEP
			thing = "people/broom"
		Nook.TOOLS:
			other = HallPlace.spot(gate + OTHER, NORTH)
			does = Figure.Pose.MEND
			thing = "people/spanner"
		Nook.TALK:
			other = HallPlace.spot(gate + OTHER, -NORTH)
			does = Figure.Pose.TALK
	_homes[stand] = home
	_masters[stand] = _figures.take(MASTER)
	_put(_masters[stand], home, _pastime(home), "people/coffee")
	if other != null:
		_put(_figures.take("worker_%d" % (stand % LOOKS)), other, does, thing)
	return things


func _put(figure: Figure, place: HallPlace, does: Figure.Pose, thing: String) -> void:
	figure.level = RampPlaces.LEVEL
	figure.has_case = false
	figure.place(place.at, place.angle, _figures.clock)
	_do(figure, place, does, thing)


func _do(figure: Figure, place: HallPlace, does: Figure.Pose, thing: String) -> void:
	_figures.drop(figure)
	figure.lift = place.lift
	if not thing.is_empty():
		figure.held = _figures.take(thing)
	figure.settle(place.angle, does, _figures.clock)
	_figures.show_figure(figure)


func _pastime(place: HallPlace) -> Figure.Pose:
	return Figure.Pose.SIP if place.is_seat else Figure.Pose.DRINK


## CARRY stands here for work at the loader, so that he goes only when that changes.
func _send(stand: int, wanted: Figure.Pose) -> void:
	var master: Figure = _masters[stand]
	if master == null or _does[stand] == wanted:
		return
	_does[stand] = wanted
	var home: HallPlace = _homes[stand]
	var column: float = RampPlaces.column(_airport.chute_cell(stand))
	var post: HallPlace = HallPlace.spot(Vector2(column, 0.0) + POST, POST_LOOKS)
	_figures.drop(master)
	master.pose = Figure.Pose.STAND
	if wanted == Figure.Pose.STAND:
		var way: PackedVector2Array = [Vector2(post.at.x, home.at.y), home.at]
		var sit: Callable = _do.bind(master, home, _pastime(home), "people/coffee")
		_figures.walk(master, way, _figures.clock, sit)
		return
	var does: Figure.Pose = Figure.Pose.WAVE if wanted == Figure.Pose.WAVE else Figure.Pose.STAND
	_figures.walk(master, [post.at], _figures.clock, _do.bind(master, post, does, ""))


static func _fits(model: String) -> bool:
	var ground: Rect2 = Prop.footprint(model, Prop.turned(Vector3.ZERO, 90.0))
	return ground.size.x <= ROOM.x and ground.size.y <= ROOM.y


## Models one behind the other, away from the road.
static func _row(models: Array, column: float, turn: float) -> Array:
	var things: Array = []
	var south: float = SOUTH
	for model: String in models:
		var ground: Rect2 = Prop.footprint(model, Prop.turned(Vector3.ZERO, rad_to_deg(turn)))
		var at: Vector2 = Vector2(column + EAST - ground.end.x, south - ground.end.y)
		things.append(
			{"model": model, "from": "west", "at": [at.x, at.y], "turn": rad_to_deg(turn)}
		)
		south -= ground.size.y + APART
	return things
