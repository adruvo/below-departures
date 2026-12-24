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
const ROAD_FREE: float = PUSH_TIME + 4.4
## So long before it turns into its stand a plane is seen and stays with its plan.
const NOTICE: float = 6.0
## Half the longest plane, and the room between two that follow each other.
const HALF: float = 4.8
const ROOM: float = 11.5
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

var _width: float


static func create(at: float, width: float) -> PlaneCourse:
	var course: PlaneCourse = PlaneCourse.new()
	course.column = at
	course._width = width
	return course


func set_push(at: float) -> void:
	push = at
	go = at + PUSH_TIME + RELEASE


## Whether it is on its way in, or on its way out, so that nothing can be changed about it.
func has_come(now: float) -> bool:
	return now > turn_in - NOTICE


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


func is_rolling(now: float) -> bool:
	return is_in_sight(now) and not is_parked(now) and (now < go - RELEASE or now >= go)


func pose(now: float) -> Transform3D:
	var at: Vector2 = Vector2(column + RampPlaces.TURN, RampPlaces.TAXIWAY)
	var heading: float = PI
	if now < turn_in:
		at.x += SPEED * (turn_in - now)
	elif now < go - RELEASE:
		var gone: float = WAY_IN
		if now < parked_from():
			var rolled: float = now - turn_in
			gone = SPEED * rolled - SPEED * SPEED * rolled * rolled / (4.0 * WAY_IN)
		elif now > push:
			gone = WAY_IN * (1.0 - smoothstep(0.0, 1.0, (now - push) / PUSH_TIME))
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
