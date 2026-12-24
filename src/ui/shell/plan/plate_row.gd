class_name PlateRow
extends Control
## Some flights side by side, only their plates.

const PLATE: Vector2 = Vector2(80.0, 32.0)
const GAP: float = 8.0
const FONT_SIZE: int = 21

var _flights: Array[FlightNow] = []


static func create(flights: Array[FlightNow]) -> PlateRow:
	var row: PlateRow = PlateRow.new()
	row._flights = flights
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.custom_minimum_size = Vector2(flights.size() * (PLATE.x + GAP) - GAP, PLATE.y)
	return row


func _draw() -> void:
	for index: int in _flights.size():
		var at: Vector2 = Vector2(index * (PLATE.x + GAP), 0.0)
		FlightBadge.draw(self, Rect2(at, PLATE), _flights[index], FONT_SIZE, true)
