class_name JamView
extends Node3D
## A pin over every place where a queue begins, with the number of bags that stand behind it. Only
## the longest queue has a red one, the others are small and dark: one alarm at a time. The belts
## themselves are lit red by the shader.

const HEIGHT: float = 1.7
const PLATE: Vector2 = Vector2(1.36, 0.96)
## So much wider for each figure after the second.
const FIGURE: float = 0.24
## The words stand above the middle, because the point of the pin is below.
const MIDDLE: float = 0.13
const ICON: float = 0.46
const LETTERS: float = 0.42
const GROW_SECONDS: float = 0.14
## How large the pins are that are not the worst.
const QUIET: float = 0.8
const READING_DISTANCE: float = 30.0
const LARGEST: float = 2.6
const LOOK_SECONDS: float = 0.5
## Pins that would touch are one. So much ground a plate covers in its own size, seen from above.
const COVERS: Vector2 = Vector2(1.5, 1.2)
## The distance has to change by this much before plates part or meet again.
const STEP: float = 1.5


class Plate:
	extends FloatingSign
	var words: Label3D
	var cell: Vector2i
	## Bags behind its own place, and whether another plate speaks for it.
	var bags: int = 0
	var is_part: bool = false
	## The size it grows to.
	var full: float = QUIET

	var _shape: MeshInstance3D
	var _paint: ShaderMaterial = Materials.fresh("pin")
	var _icon: Sprite3D

	func _init(at: Vector2i) -> void:
		super()
		cell = at
		stands_for = at
		share = 0.0
		extent = PLATE
		reading_distance = READING_DISTANCE
		largest = LARGEST
		_home = Floors.spot(at, HEIGHT)
		_shape = SignParts.shape(self, _paint)
		_icon = SignParts.picture(self, Ui.icon("jam"), Vector3.ZERO, ICON, Color.WHITE)
		words = SignParts.words(self, "", Vector3.ZERO, LETTERS, Color.WHITE)
		show_as(false)
		show_number(0)

	## The worst of all in full color, the others in the dark of the tool case with a red rim.
	func show_as(is_worst: bool) -> void:
		full = 1.0 if is_worst else QUIET
		_paint.set_shader_parameter("tint", Tokens.ALARM if is_worst else Tokens.CASE)
		_paint.set_shader_parameter("rim", Color.WHITE if is_worst else Tokens.ALARM)

	func show_number(number: int) -> void:
		var text: String = str(number)
		if text == words.text:
			return
		words.text = text
		var more: float = FIGURE * (text.length() - 2)
		extent = PLATE + Vector2(more, 0.0)
		_shape.scale = Vector3(extent.x, extent.y, 1.0)
		_paint.set_shader_parameter("extent", extent)
		_icon.position = Vector3(-0.3 - more * 0.5, MIDDLE, 0.012)
		words.position = Vector3(0.24, MIDDLE - 0.03, 0.012)

	func grow(delta: float) -> void:
		share = full if Juice.reduced_motion else move_toward(share, full, delta / GROW_SECONDS)


var _airport: Airport
var _plates: Dictionary[Vector2i, Plate] = {}
var _until_look: float = 0.0
## The distance for which the plates were put together.
var _joined_at: float = -INF


func set_up(airport: Airport) -> void:
	_airport = airport


## The plates on one floor, for a camera so far away.
func shown(floor: int, distance: float) -> Array[FloatingSign]:
	if absf(distance - _joined_at) > STEP:
		_join(distance)
	var plates: Array[FloatingSign] = []
	for plate: Plate in _plates.values():
		if Floors.of(plate.cell) == floor and not plate.is_part:
			plates.append(plate)
		else:
			plate.visible = false
	return plates


func follow(delta: float) -> void:
	for plate: Plate in _plates.values():
		plate.grow(delta)
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		refresh()


## Asks the simulation again where bags stand.
func refresh() -> void:
	var jams: PackedInt32Array = _airport.sim.jams()
	var found: Dictionary[Vector2i, int] = {}
	for index: int in range(0, jams.size(), 3):
		found[Vector2i(jams[index], jams[index + 1])] = jams[index + 2]
	show_queues(found)


## A plate for every one of these places, with so many bags behind it.
func show_queues(found: Dictionary[Vector2i, int]) -> void:
	for cell: Vector2i in _plates.keys():
		if not found.has(cell):
			_plates[cell].queue_free()
			_plates.erase(cell)
	for cell: Vector2i in found:
		if not _plates.has(cell):
			_plates[cell] = _new_plate(cell)
		_plates[cell].bags = found[cell]
	_joined_at = -INF


## The one with the most bags speaks for all that it would touch, and says how many there are.
func _join(distance: float) -> void:
	_joined_at = distance
	var plates: Array[Plate] = _plates.values()
	plates.sort_custom(_is_before)
	var heads: Array[Plate] = []
	var sums: PackedInt32Array = PackedInt32Array()
	for plate: Plate in plates:
		var room: Vector2 = COVERS * plate.size_at(distance)
		var head: int = heads.find_custom(
			func(other: Plate) -> bool:
				var away: Vector2i = (other.cell - plate.cell).abs()
				return (
					Floors.of(other.cell) == Floors.of(plate.cell)
					and away.x < room.x
					and away.y < room.y
				)
		)
		plate.is_part = head >= 0
		if head >= 0:
			sums[head] += plate.bags
		else:
			heads.append(plate)
			sums.append(plate.bags)
	var most: int = 0
	for sum: int in sums:
		most = maxi(most, sum)
	var worst: int = sums.find(most)
	for index: int in heads.size():
		heads[index].show_number(sums[index])
		heads[index].show_as(index == worst)


static func _is_before(one: Plate, other: Plate) -> bool:
	return one.bags > other.bags or (one.bags == other.bags and one.cell < other.cell)


func shown_count() -> int:
	return _plates.size()


## One of the places, anything while there is none.
func first_cell() -> Vector2i:
	return Vector2i.ZERO if _plates.is_empty() else _plates.keys()[0]


func _new_plate(cell: Vector2i) -> Plate:
	var plate: Plate = Plate.new(cell)
	add_child(plate)
	return plate
