class_name PlaneCourse
extends RefCounted
## One plane through its day, as places at times: lands in the east, rolls along the taxiway, turns
## into its stand, is pushed back and leaves in the west. Every place follows from the clock alone,
## so it does not matter when somebody looks, or how fast the day runs.

const SPEED: float = 9.0
## Along the turn and on to the stand.
const WAY_IN: float = (
	PI * 0.5 * RampPlaces.TURN + (RampPlaces.PLANE - RampPlaces.TAXIWAY - RampPlaces.TURN)
)
## It brakes evenly all along this way.
const BRAKING: float = 2.0 * WAY_IN / SPEED
const PUSH_TIME: float = 4.4
## The tractor lets go and gets out of the way.
const RELEASE: float = 3.0
const START_TIME: float = 2.0
const START_WAY: float = SPEED * START_TIME * 0.5
## How long after a push back the road behind the stand is free again.
const ROAD_FREE: float = PUSH_TIME
const TRACTOR_ROOM: float = 2.8
## A plane that turns in is off the taxiway after this.
const TURN_CLEAR: float = 2.2
## So long before a plane is seen it stays with its plan.
const NOTICE: float = 1.0
## It is in the air this far beyond the hall in the east, and so far before its end in the west.
const TOUCH: float = 4.0
const LIFT: float = 1.0
const OUT_OF_SIGHT: float = 58.0

var flight: int
var stand: int
var column: float
var open: float
var close: float
var model: String
var color: Color
## Seconds of the day: the turn into the stand, the push back, and when it rolls off by itself.
var turn_in: float = INF
var push: float = INF
var go: float = INF
## How long it stays after the last call.
var farewell: float = 0.0

var _width: float


static func create(at: float, width: float) -> PlaneCourse:
	var course: PlaneCourse = PlaneCourse.new()
	course.column = at
	course._width = width
	return course


## The same plane, for a planner that works while the picture still shows this one.
func copy() -> PlaneCourse:
	var other: PlaneCourse = PlaneCourse.create(column, _width)
	other.flight = flight
	other.stand = stand
	other.open = open
	other.close = close
	other.model = model
	other.color = color
	other.turn_in = turn_in
	other.push = push
	other.go = go
	other.farewell = farewell
	return other


func set_push(at: float) -> void:
	push = at
	go = at + PUSH_TIME + RELEASE


## Whether it is on its way in, or on its way out, so that nothing can be changed about it.
func has_come(now: float) -> bool:
	return now > seen_from() - NOTICE


func has_left(now: float) -> bool:
	return now > push - 1.0


func parked_from() -> float:
	return turn_in + BRAKING


func is_parked(now: float) -> bool:
	return now >= parked_from() and now < push


func is_in_sight(now: float) -> bool:
	return (
		now > turn_in - (_width + OUT_OF_SIGHT - column) / SPEED and _west_of(now) > -OUT_OF_SIGHT
	)


## Whether anything is to be seen of it within so many seconds, before or after.
func is_near(now: float, seconds: float) -> bool:
	return now > seen_from() - StandsView.MARSHAL_FROM - seconds and now < gone_at() + seconds


func is_rolling(now: float) -> bool:
	return is_in_sight(now) and not is_parked(now) and (now < go - RELEASE or now >= go)


func pose(now: float) -> Transform3D:
	var at: Vector2 = Vector2(column + RampPlaces.TURN, RampPlaces.TAXIWAY)
	var heading: float = PI
	if now < turn_in:
		at.x += SPEED * (turn_in - now)
	elif now < go - RELEASE:
		var gone: float = _gone_in(now)
		var turned: float = minf(gone / RampPlaces.TURN, PI * 0.5)
		heading = PI + turned
		at.x = column + RampPlaces.TURN * (1.0 - sin(turned))
		at.y = (
			RampPlaces.TAXIWAY
			+ RampPlaces.TURN * (1.0 - cos(turned))
			+ maxf(gone - PI * 0.5 * RampPlaces.TURN, 0.0)
		)
	else:
		at.x = _west_of(now)
	var air: Vector2 = _air(at.x)
	at.y -= 1.3 * smoothstep(3.0, -5.0, at.x)
	var basis: Basis = Basis(Vector3.UP, heading) * Basis(Vector3.BACK, air.y)
	return Transform3D(basis, Vector3(at.x, RampPlaces.LEVEL + air.x, at.y))


## How far east it is, for the taxiway only.
func along(now: float) -> float:
	if now < turn_in:
		return column + RampPlaces.TURN + SPEED * (turn_in - now)
	if now < go - RELEASE:
		return (
			column + RampPlaces.TURN * (1.0 - sin(minf(_gone_in(now) / RampPlaces.TURN, PI * 0.5)))
		)
	return _west_of(now)


## Whether it only rolls on at its full speed between these times.
func is_steady(from: float, until: float) -> bool:
	return until <= turn_in or from >= go + START_TIME


## Room before its nose for the tractor that pushed it.
func tractor_room(now: float) -> float:
	return TRACTOR_ROOM if now >= push and now < go + START_TIME else 0.0


## When it is first seen in the east, and when it is gone in the west.
func seen_from() -> float:
	return turn_in - (_width + OUT_OF_SIGHT - column) / SPEED


func gone_at() -> float:
	return go + START_TIME + (column + RampPlaces.TURN - START_WAY + OUT_OF_SIGHT) / SPEED


## The way from the taxiway to where it stands now, on its way in or pushed back.
func _gone_in(now: float) -> float:
	if now < parked_from():
		var rolled: float = now - turn_in
		return SPEED * rolled - SPEED * SPEED * rolled * rolled / (4.0 * WAY_IN)
	if now > push:
		return WAY_IN * (1.0 - smoothstep(0.0, 1.0, (now - push) / PUSH_TIME))
	return WAY_IN


## On its own along the taxiway after the push back.
func _west_of(now: float) -> float:
	var rolled: float = now - go
	var start: float = column + RampPlaces.TURN
	if rolled <= 0.0:
		return start
	if rolled < START_TIME:
		return start - SPEED * rolled * rolled / (2.0 * START_TIME)
	return start - START_WAY - SPEED * (rolled - START_TIME)


## Height over the ground and how far the nose is up, for a place along the taxiway.
func _air(x: float) -> Vector2:
	var over: float = maxf(x - _width - TOUCH, 0.0) + maxf(LIFT - x, 0.0)
	return Vector2(over * over / (over + 22.0) * 0.55, minf(over * 0.02, 0.2))
