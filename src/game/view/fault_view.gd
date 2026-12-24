class_name FaultView
extends Node3D
## A yellow mark over every mistake in the machine. What it says is asked for by pointing at it, see
## CursorLabel, and by a click on the part, see PartPanel.

const HEIGHT: float = 1.5
const PLATE: Vector2 = Vector2(0.9, 0.9)
const ICON: float = 0.86
const READING_DISTANCE: float = 30.0
const LOOK_SECONDS: float = 0.5


class Mark:
	extends FloatingSign

	func _init(at: Vector2i) -> void:
		super()
		stands_for = at
		extent = PLATE
		reading_distance = READING_DISTANCE
		_home = Floors.spot(at, HEIGHT)


## Off in the menu, where nobody mends anything.
var is_wanted: bool = true

var _airport: Airport
var _marks: Dictionary[Vector2i, Mark] = {}
var _until_look: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport
	refresh()


## The marks on one floor.
func shown(floor: int) -> Array[FloatingSign]:
	var marks: Array[FloatingSign] = []
	for mark: Mark in _marks.values():
		if is_wanted and Floors.of(mark.stands_for) == floor:
			marks.append(mark)
		else:
			mark.visible = false
	return marks


func follow(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		refresh()


func refresh() -> void:
	_until_look = LOOK_SECONDS
	var found: Dictionary[Vector2i, bool] = {}
	var cells: PackedInt32Array = _airport.sim.fault_cells()
	for index: int in range(0, cells.size(), 2):
		found[Vector2i(cells[index], cells[index + 1])] = true
	for cell: Vector2i in _marks.keys():
		if not found.has(cell):
			_marks[cell].queue_free()
			_marks.erase(cell)
	for cell: Vector2i in found:
		if not _marks.has(cell):
			_marks[cell] = _new_mark(cell)


func has_mark(cell: Vector2i) -> bool:
	return _marks.has(cell)


func _new_mark(cell: Vector2i) -> Mark:
	var mark: Mark = Mark.new(cell)
	add_child(mark)
	SignParts.picture(mark, Ui.icon("warning"), Vector3.ZERO, ICON, Color.WHITE)
	return mark
