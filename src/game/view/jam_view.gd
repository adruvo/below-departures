class_name JamView
extends Node3D
## A red plate over every place where a queue begins, with the number of bags that stand behind it.
## The belts themselves are lit red by the shader.

const HEIGHT: float = 1.9
const PLATE: Vector2 = Vector2(1.5, 0.7)
const ICON: float = 0.56
const LETTERS: float = 0.42
const READING_DISTANCE: float = 30.0
const LARGEST: float = 2.6
const LOOK_SECONDS: float = 0.5
const BOUNCE: float = 0.1


class Plate:
	extends Node3D
	var words: Label3D
	var cell: Vector2i


var _airport: Airport
var _plates: Dictionary[Vector2i, Plate] = {}
var _until_look: float = 0.0
var _age: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport


func follow(camera: Camera3D, distance: float, floor: int, delta: float) -> void:
	_age += delta
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		refresh()
	var size: float = clampf(distance / READING_DISTANCE, 0.8, LARGEST)
	var bounce: float = 0.0 if Juice.reduced_motion else absf(sin(_age * 2.4)) * BOUNCE
	for plate: Plate in _plates.values():
		plate.visible = Floors.of(plate.cell) == floor
		plate.basis = camera.global_basis.scaled(Vector3.ONE * size)
		plate.position = Floors.spot(plate.cell, HEIGHT + size * 0.4 + bounce)


## Asks the simulation again where bags stand.
func refresh() -> void:
	var jams: PackedInt32Array = _airport.sim.jams()
	var found: Dictionary[Vector2i, int] = {}
	for index: int in range(0, jams.size(), 3):
		found[Vector2i(jams[index], jams[index + 1])] = jams[index + 2]
	for cell: Vector2i in _plates.keys():
		if not found.has(cell):
			_plates[cell].queue_free()
			_plates.erase(cell)
	for cell: Vector2i in found:
		if not _plates.has(cell):
			_plates[cell] = _new_plate(cell)
		_plates[cell].words.text = str(found[cell])


func shown_count() -> int:
	return _plates.size()


func _new_plate(cell: Vector2i) -> Plate:
	var plate: Plate = Plate.new()
	plate.cell = cell
	add_child(plate)
	SignParts.plate(plate, 0.0, PLATE, Palette.ALARM)
	var icon: Texture2D = Ui.icon("jam")
	SignParts.picture(plate, icon, Vector3(-0.4, 0.0, 0.012), ICON, Palette.TEXT)
	plate.words = SignParts.words(plate, "", Vector3(0.34, -0.03, 0.012), LETTERS, Palette.TEXT)
	return plate
