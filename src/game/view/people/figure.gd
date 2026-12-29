class_name Figure
extends RefCounted
## One figure of a crowd: it is somewhere, or goes straight from there to somewhere else. Where it
## is at any moment follows from when it set out, so nobody moves it frame by frame: `Figures` tells
## the picture when something about it changes, and people.gdshaderinc does the walking.

## What it does, as people.gdshaderinc numbers it. From SIT to SIP somebody sits.
enum Pose {
	STAND,
	SIT,
	READ,
	SLEEP,
	KNIT,
	SIP,
	CARRY,
	SWEEP,
	MEND,
	WAVE,
	TALK,
	DRINK,
	DOG,
	PERCH,
	DOWN,
	KNEEL,
	LIE
}

## Fields a second, and fields that two steps make. Both are in the shader too.
const SPEED: float = 1.5
const STRIDE: float = 0.72
const WITHOUT_CASE: int = 32
## The most that a seat may be higher than a hip.
const MOST_LIFT: float = 0.49

## Which model it is and which instance of it, see Figures.
var group: int = 0
var instance: int = 0
var level: float = 0.0
var size: float = 1.0
var pose: Pose = Pose.STAND
## How much higher than a hip the seat is.
var lift: float = 0.0
var has_case: bool = true
var facing: float = 0.0
## Where it goes on to.
var way: PackedVector2Array = PackedVector2Array()
## Counts its plans. Whoever waits for an old one knows that it is over.
var plan: int = 0
## What it holds, and who goes beside it.
var held: Figure
var friend: Figure
var friend_away: Vector2 = Vector2.ZERO

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _since: float = 0.0
var _turned: float = 0.0
var _gone: float = 0.0


## Puts it somewhere at once.
func place(at: Vector2, angle: float, now: float) -> void:
	_from = at
	_to = at
	_since = now
	_turned = 0.0
	facing = angle


func at(now: float) -> Vector2:
	return _from.move_toward(_to, maxf(now - _since, 0.0) * SPEED)


## Where it goes, or stands.
func goal() -> Vector2:
	return _to


func sets_out() -> float:
	return _since


func arrives() -> float:
	return _since + _from.distance_to(_to) / SPEED


## Goes straight to `wanted`, beginning at `start`.
func set_out(wanted: Vector2, start: float) -> void:
	var here: Vector2 = at(start)
	_gone = fposmod(_gone + _from.distance_to(here), STRIDE * size)
	_from = here
	_to = wanted
	_since = start
	if here.distance_squared_to(wanted) > 0.0001:
		_face(-(wanted - here).angle())
	else:
		_turned = 0.0


## Stays where it is, looks there and does something else.
func settle(angle: float, does: Pose, now: float) -> void:
	set_out(at(now), now)
	_face(angle)
	pose = does


func is_seated() -> bool:
	return pose >= Pose.SIT and pose <= Pose.SIP


## Where it set out, looking ahead. `aside` is for whoever goes beside it, ahead and to the right.
func stand(aside: Vector2 = Vector2.ZERO) -> Transform3D:
	var basis: Basis = Basis(Vector3.UP, facing)
	var beside: Vector3 = basis * Vector3(aside.x, 0.0, aside.y)
	return Transform3D(basis.scaled(Vector3.ONE * size), Vector3(_from.x, level, _from.y) + beside)


## What the shader learns: when it set out, how far it goes, how it was turned, what it does.
func told(does: Pose) -> Color:
	var share: float = minf(lift, MOST_LIFT) * 2.0 if is_seated() else _gone / (STRIDE * size)
	var number: float = does + (0 if has_case else WITHOUT_CASE) + clampf(share, 0.0, 1.0) * 0.98
	return Color(_since, _from.distance_to(_to), _turned, number)


func _face(angle: float) -> void:
	_turned = wrapf(facing - angle, -PI, PI)
	facing = angle
