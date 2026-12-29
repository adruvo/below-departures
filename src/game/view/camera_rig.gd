class_name CameraRig
extends Node3D
## The camera looks at a point on the floor. The pit is open to the south and east, so it may
## turn between those two sides, from close to a single suitcase up to the whole airport.

const PITCH_NEAR: float = 34.0
const PITCH_FAR: float = 56.0
const YAW_LEFT: float = -12.0
const YAW_RIGHT: float = 88.0
const NEAREST: float = 9.0
const PAN_SPEED: float = 0.85
const TURN_SPEED: float = 75.0
const ZOOM_STEP: float = 1.14
const SMOOTHNESS: float = 11.0
## Nearer than this to where it goes the picture stands still.
const REST: float = 0.05
const FOV: float = 30.0
const FRAME_STEPS: int = 12
## Share of the screen that stays free of panels, to each side of the middle.
const FREE: Vector2 = Vector2(1.0, 0.95)

## Where the camera wants to be; the real one follows softly.
var target: Vector3 = Vector3.ZERO
var yaw: float = 34.0
var distance: float = 48.0
## Height of the highest floor of the airport.
var top: float = 0.0

var _limits: Rect2 = Rect2(0.0, 0.0, 10.0, 10.0)
var _farthest: float = 100.0
var _now_target: Vector3
var _now_yaw: float
## On its way to a place that something wants to show.
var _is_flying: bool = false
var _now_distance: float

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	camera.fov = FOV
	cut()


## Lets the camera roam over the pit and a little of the apron.
func set_limits(size: Vector2i) -> void:
	_limits = Rect2(-6.0, -14.0, size.x + 10.0, size.y + 16.0)
	_farthest = maxf(size.x, size.y) * 2.7


## `eye` is where in the picture the field comes to lie, as a share of it.
func look_at_cell(
	cell: Vector2, new_distance: float, new_yaw: float, eye: Vector2 = Vector2(0.5, 0.5)
) -> void:
	target = Vector3(cell.x, target.y, cell.y)
	distance = new_distance
	yaw = new_yaw
	_is_flying = true
	if not eye.is_equal_approx(Vector2(0.5, 0.5)):
		target -= _floor_below(eye)


## The point of the floor that is seen at this share of the picture, from the middle of it.
func _floor_below(eye: Vector2) -> Vector3:
	var from: Vector3 = _away(distance, yaw) * distance
	var place: Transform3D = Transform3D(Basis(), from).looking_at(Vector3.ZERO)
	var slope: float = tan(deg_to_rad(FOV) * 0.5)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var across: float = (eye.x * 2.0 - 1.0) * slope * view.aspect()
	var along: Vector3 = place.basis * Vector3(across, (1.0 - eye.y * 2.0) * slope, -1.0)
	return from - along * (from.y / along.y)


## Shows a whole piece of floor as large as it fits between the panels of the screen, from the
## side out of `yaws` that brings it closest.
func frame(area: Rect2, yaws: PackedFloat32Array) -> void:
	var best: float = INF
	for side: float in yaws:
		var away: float = _distance_for(area, side)
		if away < best:
			best = away
			look_at_cell(area.get_center(), away, side)


func _distance_for(area: Rect2, side: float) -> float:
	var near: float = NEAREST
	var far: float = _farthest
	for step: int in FRAME_STEPS:
		var middle: float = (near + far) * 0.5
		if _fits(area, middle, side):
			far = middle
		else:
			near = middle
	return far


## No further away than this. What is near the gates stays in the picture.
func come_closer(most: float) -> void:
	if distance > most:
		target.z *= most / distance
		distance = most


## Jumps to the target without a glide.
func cut() -> void:
	_is_flying = false
	_now_target = target
	_now_yaw = yaw
	_now_distance = distance
	_place()


## The picture was on its way to a place that the player did not steer to. Whoever puts a hand on
## the floor means what lies there now, and a belt drawn from here must not run on with it.
func end_flight() -> void:
	if not _is_flying:
		return
	_is_flying = false
	target = _now_target
	yaw = _now_yaw
	distance = _now_distance


## Whether the picture stands still, so that a field is where it was a moment ago.
func is_at_rest() -> bool:
	var is_there: bool = _now_target.distance_to(target) < REST
	return is_there and absf(_now_distance - distance) < REST and absf(_now_yaw - yaw) < REST


func pan(direction: Vector2, delta: float) -> void:
	var step: Vector2 = direction * distance * PAN_SPEED * delta
	_shift(step.rotated(-deg_to_rad(_now_yaw)))


## Keeps the point of the floor that was grabbed under the pointer.
func drag(from: Vector3, to: Vector3) -> void:
	_shift(Vector2(from.x - to.x, from.z - to.z))
	_now_target = target


func turn(direction: float, delta: float) -> void:
	yaw = clampf(yaw + direction * TURN_SPEED * delta, YAW_LEFT, YAW_RIGHT)


## Positive steps go closer. `towards` stays where it is on the screen.
func zoom(steps: float, towards: Vector3 = Vector3.INF) -> void:
	_is_flying = false
	var before: float = distance
	distance = clampf(distance * pow(ZOOM_STEP, -steps), NEAREST, _farthest)
	if towards != Vector3.INF:
		var pull: Vector3 = (towards - target) * (1.0 - distance / before)
		_shift(Vector2(pull.x, pull.z))


func current_distance() -> float:
	return _now_distance


## From a point of the floor to what lies over it for the eye, for every field of height. `away` and
## `side` are the distance and the yaw of the camera.
static func leaning(away: float, side: float) -> Vector2:
	var eye: Vector3 = _away(away, side)
	return Vector2(eye.x, eye.z) / eye.y


## What the eye sees at this height in front of a point of the floor.
func point_over(spot: Vector2, height: float) -> Vector2:
	var eye: Vector3 = camera.position
	return spot.lerp(Vector2(eye.x, eye.z), clampf(height / maxf(eye.y, 0.1), 0.0, 1.0))


## Point on the floor that is on show, under a position on the screen.
func floor_point(screen: Vector2) -> Vector3:
	return _point_at(screen, _now_target.y)


## The same `above` the floor on show, for things that hang there.
func point_above(screen: Vector2, above: float) -> Vector3:
	return _point_at(screen, _now_target.y + above)


## Looks at the ground at this height from now on.
func set_level(height: float) -> void:
	target.y = height


func _point_at(screen: Vector2, level: float) -> Vector3:
	var from: Vector3 = camera.project_ray_origin(screen)
	var along: Vector3 = camera.project_ray_normal(screen)
	var height: float = level + BagView.BELT_HEIGHT * 0.5
	if along.y > -0.01:
		return target
	return from + along * ((height - from.y) / along.y)


## Rectangle that covers what is on screen of all floors, with room for what comes in.
func window() -> Rect2:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var rect: Rect2 = Rect2(Vector2(_now_target.x, _now_target.z), Vector2.ZERO)
	for corner: Vector2 in [Vector2.ZERO, Vector2(view.x, 0.0), Vector2(0.0, view.y), view]:
		for level: float in [0.0, top]:
			var point: Vector3 = _point_at(corner, level)
			rect = rect.expand(Vector2(point.x, point.z))
	return rect.grow(4.0)


## Where a field is in the picture: from -1 to 1 across and down, more when it is out of sight.
func seen_at(cell: Vector2i) -> Vector2:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var spot: Vector3 = camera.global_transform.affine_inverse() * Floors.spot(cell, 0.0)
	# What lies behind the camera is still on its side.
	var reach: float = maxf(-spot.z, 0.1) * tan(deg_to_rad(FOV) * 0.5)
	return Vector2(spot.x / (reach * view.aspect()), -spot.y / reach)


func _process(delta: float) -> void:
	var weight: float = 1.0 - exp(-SMOOTHNESS * delta)
	_now_target = _now_target.lerp(target, weight)
	_now_yaw = lerpf(_now_yaw, yaw, weight)
	_now_distance = lerpf(_now_distance, distance, weight)
	_is_flying = _is_flying and not is_at_rest()
	_place()


func _shift(by: Vector2) -> void:
	_is_flying = false
	target.x = clampf(target.x + by.x, _limits.position.x, _limits.end.x)
	target.z = clampf(target.z + by.y, _limits.position.y, _limits.end.y)


func _fits(area: Rect2, from: float, new_yaw: float) -> bool:
	var middle: Vector3 = Vector3(area.get_center().x, 0.0, area.get_center().y)
	var place: Transform3D = Transform3D(Basis(), middle + _away(from, new_yaw) * from)
	var view: Transform3D = place.looking_at(middle).affine_inverse()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var slope: float = tan(deg_to_rad(FOV) * 0.5)
	for corner: Vector2 in [
		area.position,
		area.end,
		Vector2(area.end.x, area.position.y),
		Vector2(area.position.x, area.end.y)
	]:
		var seen: Vector3 = view * Vector3(corner.x, 0.0, corner.y)
		var depth: float = -seen.z * slope
		if depth <= 0.0 or absf(seen.y) > depth * FREE.y:
			return false
		if absf(seen.x) > depth * FREE.x * screen.x / screen.y:
			return false
	return true


## Direction from the target to the camera.
static func _away(from: float, new_yaw: float) -> Vector3:
	var far: float = clampf(inverse_lerp(NEAREST, 60.0, from), 0.0, 1.0)
	var pitch: float = lerpf(PITCH_NEAR, PITCH_FAR, sqrt(far))
	var away: Vector3 = Vector3(0.0, 0.0, 1.0).rotated(Vector3.RIGHT, -deg_to_rad(pitch))
	return away.rotated(Vector3.UP, deg_to_rad(new_yaw))


func _place() -> void:
	camera.position = _now_target + _away(_now_distance, _now_yaw) * _now_distance
	camera.near = maxf(0.1, _now_distance * 0.02)
	camera.far = 300.0 + _now_distance * 2.0
	camera.look_at_from_position(camera.position, _now_target, Vector3.UP)
