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
const FOV: float = 30.0

## Where the camera wants to be; the real one follows softly.
var target: Vector3 = Vector3.ZERO
var yaw: float = 34.0
var distance: float = 48.0

var _limits: Rect2 = Rect2(0.0, 0.0, 10.0, 10.0)
var _farthest: float = 100.0
var _now_target: Vector3
var _now_yaw: float
var _now_distance: float

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	camera.fov = FOV
	cut()


## Lets the camera roam over the pit and a little of the apron.
func set_limits(size: Vector2i) -> void:
	_limits = Rect2(-6.0, -14.0, size.x + 10.0, size.y + 16.0)
	_farthest = maxf(size.x, size.y) * 2.7


func look_at_cell(cell: Vector2, new_distance: float, new_yaw: float) -> void:
	target = Vector3(cell.x, 0.0, cell.y)
	distance = new_distance
	yaw = new_yaw


## Jumps to the target without a glide.
func cut() -> void:
	_now_target = target
	_now_yaw = yaw
	_now_distance = distance
	_place()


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
	var before: float = distance
	distance = clampf(distance * pow(ZOOM_STEP, -steps), NEAREST, _farthest)
	if towards != Vector3.INF:
		var pull: Vector3 = (towards - target) * (1.0 - distance / before)
		_shift(Vector2(pull.x, pull.z))


func current_distance() -> float:
	return _now_distance


## Point on the floor under a position on the screen.
func floor_point(screen: Vector2) -> Vector3:
	var from: Vector3 = camera.project_ray_origin(screen)
	var along: Vector3 = camera.project_ray_normal(screen)
	var height: float = BagView.BELT_HEIGHT * 0.5
	if along.y > -0.01:
		return target
	return from + along * ((height - from.y) / along.y)


## Rectangle of the floor that covers everything on screen, with room for what comes in.
func window() -> Rect2:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var rect: Rect2 = Rect2(Vector2(_now_target.x, _now_target.z), Vector2.ZERO)
	for corner: Vector2 in [Vector2.ZERO, Vector2(view.x, 0.0), Vector2(0.0, view.y), view]:
		var point: Vector3 = floor_point(corner)
		rect = rect.expand(Vector2(point.x, point.z))
	return rect.grow(4.0)


func _process(delta: float) -> void:
	var weight: float = 1.0 - exp(-SMOOTHNESS * delta)
	_now_target = _now_target.lerp(target, weight)
	_now_yaw = lerpf(_now_yaw, yaw, weight)
	_now_distance = lerpf(_now_distance, distance, weight)
	_place()


func _shift(by: Vector2) -> void:
	target.x = clampf(target.x + by.x, _limits.position.x, _limits.end.x)
	target.z = clampf(target.z + by.y, _limits.position.y, _limits.end.y)


func _place() -> void:
	var far: float = clampf(inverse_lerp(NEAREST, 60.0, _now_distance), 0.0, 1.0)
	var pitch: float = lerpf(PITCH_NEAR, PITCH_FAR, sqrt(far))
	var away: Vector3 = Vector3(0.0, 0.0, 1.0).rotated(Vector3.RIGHT, -deg_to_rad(pitch))
	away = away.rotated(Vector3.UP, deg_to_rad(_now_yaw))
	camera.position = _now_target + away * _now_distance
	camera.near = maxf(0.1, _now_distance * 0.02)
	camera.far = 300.0 + _now_distance * 2.0
	camera.look_at_from_position(camera.position, _now_target, Vector3.UP)
