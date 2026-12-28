class_name FloatingSign
extends Node3D
## A sign that floats over a place in the hall and always faces the player. Grows with the distance,
## so that it stays readable. Where it may be on the screen is decided by FloatingSigns.

const SLIDE_SPEED: float = 14.0
## A sign this close to its place, in its own heights, is there.
const THERE: float = 0.002
const NOTHING: Vector2i = Vector2i(-1000, -1000)

## The part it speaks about, for a click on the sign.
var stands_for: Vector2i = NOTHING
## It warns of the part and says nothing that can be changed: what lies beneath it goes first.
var is_alarm: bool = false
## Room it needs in front of the camera, before it grows with the distance.
var extent: Vector2 = Vector2.ZERO
## The distance at which it has its natural size, and how much it may shrink and grow.
var reading_distance: float = 30.0
var smallest: float = 0.75
var largest: float = 2.1
## Grows to 1 when the sign appears and falls to 0 when it leaves.
var share: float = 1.0
## Whether `share` and `extent` change while it is there. Other signs stay as they were made.
var comes_and_goes: bool = false

## Where it would like to be.
var _home: Vector3
## How far it is from there and how far it shall be, in its own heights.
var _shift: Vector2 = Vector2.ZERO
var _wanted: Vector2 = Vector2.ZERO
var _is_placed: bool = false
## Pixels for one unit of the sign when it was last asked for its box.
var _pixels: float = 1.0
var _seen_from: Transform3D
var _seen_share: float = -1.0


func _init() -> void:
	visible = false


func size_at(distance: float) -> float:
	return clampf(distance / reading_distance, smallest, largest)


## The place on the screen it would like to have.
func box(camera: Camera3D, distance: float) -> Rect2:
	var middle: Vector2 = camera.unproject_position(_home)
	_pixels = _pixels_at(middle, camera, distance)
	var half: Vector2 = extent * _pixels * 0.5
	return Rect2(middle - half, half * 2.0)


## The place on the screen where it is now.
func shown_box(camera: Camera3D, distance: float) -> Rect2:
	var middle: Vector2 = camera.unproject_position(global_position)
	var home: Vector2 = camera.unproject_position(_home)
	var half: Vector2 = extent * _pixels_at(home, camera, distance) * 0.5
	return Rect2(middle - half, half * 2.0)


## Stands `shift` pixels beside the last `box`. `SignLayout.NO_ROOM` takes it away.
func make_room(shift: Vector2) -> void:
	visible = shift != SignLayout.NO_ROOM
	if not visible:
		_is_placed = false
		return
	_wanted = shift / maxf(extent.y * _pixels, 1.0)
	# What was not there before has no old place to come from.
	if not _is_placed:
		_shift = _wanted
		_seen_share = -1.0
	_is_placed = true


## Looks at the camera and slides to its place. Returns whether it is still on its way.
func face(camera: Camera3D, distance: float, delta: float) -> bool:
	var is_there: bool = _shift.distance_to(_wanted) < THERE and share == _seen_share
	if not visible or (is_there and camera.global_transform == _seen_from):
		return false
	_seen_from = camera.global_transform
	_seen_share = share
	_shift = _shift.lerp(_wanted, 1.0 - exp(-SLIDE_SPEED * delta))
	var size: float = size_at(distance)
	var way: Vector3 = camera.global_basis.x * _shift.x - camera.global_basis.y * _shift.y
	basis = camera.global_basis.scaled(Vector3.ONE * size * maxf(share, 0.001))
	position = _home + way * extent.y * size
	return true


## A dark or colored plate that is as wide as its words. Returns its width.
func add_word(text: String, height: float, letters: float, ink: Color, color: Color) -> float:
	var words: Label3D = SignParts.words(self, text, Vector3(0.0, -0.03, 0.012), letters, ink)
	var size: Vector2 = words.font.get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size
	)
	var width: float = maxf(size.x * words.pixel_size + 0.26, 0.6)
	SignParts.plate(self, 0.0, Vector2(width, height), color)
	extent = Vector2(width, height)
	return width


## How many pixels one unit of the sign takes on the screen, `middle` is where its home is there.
func _pixels_at(middle: Vector2, camera: Camera3D, distance: float) -> float:
	var side: Vector3 = _home + camera.global_basis.x * size_at(distance)
	return middle.distance_to(camera.unproject_position(side))
