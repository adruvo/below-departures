class_name HallLayout
extends RefCounted
## Furniture for a departures hall whose look does not say where everything stands: rows of seats
## back to back wherever no line and no way to a desk is, a cafe with tables, plants at the ends. It
## keeps to the fields people walk on, so that every seat can be reached.

const CAFE: String = "people/cafe"
const TABLE: String = "people/cafe_table"
## Rows of seats: middles of two benches side by side and one across the aisle.
const BENCHES: PackedFloat32Array = [-10.0, -8.0, -5.0]
## Seats for one only are put into single fields.
const CHAIRS: PackedFloat32Array = [-10.5, -9.5, -8.5, -5.5, -4.5]
## Along the windows, between the ways of two lines, these take turns.
const WINDOW: float = -12.3
const AT_WINDOW: Array[String] = ["people/trolleys", "people/vending"]
const WINDOW_TURNS: PackedFloat32Array = [90.0, 0.0]
const PLANTS: PackedFloat32Array = [-3.5, -12.5]
## The first field that is not in front of the cups.
const NORTH: int = 3
## A cafe needs so many rows, two rows of seats back to back four, one row two.
const CAFE_ROWS: int = 4
const CAFE_AT: float = -12.0
const CAFE_BESIDE: float = -10.0
const TABLES_BESIDE: PackedFloat32Array = [-7.5, -5.0]
const TABLES: PackedVector2Array = [Vector2(-9.5, -1.0), Vector2(-9.5, 1.5), Vector2(-7.5, 0.5)]


## Things in the format of `hall` in a look. `openings` are the rows of the check-in, `length` is
## the number of rows.
static func of(openings: PackedInt32Array, length: int, bench: String, plant: String) -> Array:
	var things: Array = []
	var parts: Array[Vector2i] = free_rows(openings, length)
	var has_cafe: bool = false
	if parts.all(func(part: Vector2i) -> bool: return part.y < CAFE_ROWS):
		# No room to go around it: it stands along the first line instead.
		has_cafe = true
		var row: float = parts.pop_front().x + 1.4
		things.append(_thing(CAFE, Vector2(CAFE_BESIDE, row), 90.0))
		for x: float in TABLES_BESIDE:
			things.append(_thing(TABLE, Vector2(x, row + 0.1), 90.0))
	for free: Vector2i in parts:
		var from: int = free.x
		var rows: int = free.y
		if rows >= CAFE_ROWS and not has_cafe:
			has_cafe = true
			if rows > CAFE_ROWS * 2:
				# A long one: seats begin behind the cafe.
				rows = CAFE_ROWS
				parts.append(Vector2i(from + rows + 1, free.y - rows - 1))
			var middle: float = from + rows * 0.5
			things.append(_thing(CAFE, Vector2(CAFE_AT, middle), 0.0))
			for table: Vector2 in TABLES:
				things.append(_thing(TABLE, Vector2(table.x, floorf(middle) + table.y), 0.0))
			things.append(_thing(plant, Vector2(PLANTS[0], from + 0.5), 30.0))
			continue
		var back: float = from + 1.5
		_add_row(things, bench, back, 90.0)
		if rows >= 4:
			_add_row(things, bench, back + 1.0, -90.0)
		if rows >= 7:
			_add_row(things, bench, back + 4.0, 90.0)
		if rows >= 9:
			_add_row(things, bench, back + 5.0, -90.0)
		things.append(_thing(plant, Vector2(PLANTS[0], back), 40.0))
		things.append(_thing(plant, Vector2(PLANTS[1], back + 0.5), 10.0))
	for index: int in openings.size():
		var kind: int = index % AT_WINDOW.size()
		var at: Vector2 = Vector2(WINDOW, openings[index] + 0.5)
		things.append(_thing(AT_WINDOW[kind], at, WINDOW_TURNS[kind]))
	return things


## First row and number of rows of every part of the hall that no line needs.
static func free_rows(openings: PackedInt32Array, length: int) -> Array[Vector2i]:
	var sorted: PackedInt32Array = openings.duplicate()
	sorted.sort()
	sorted.append(length + DeskLine.ROWS)
	var free: Array[Vector2i] = []
	var from: int = NORTH
	for row: int in sorted:
		var to: int = mini(row - DeskLine.ROWS, length)
		if to - from >= 2:
			free.append(Vector2i(from, to - from))
		from = maxi(from, row + DeskLine.ROWS + 1)
	return free


static func _add_row(things: Array, bench: String, z: float, turn: float) -> void:
	var is_single: bool = Seats.count(bench) < 2
	for x: float in CHAIRS if is_single else BENCHES:
		things.append(_thing(bench, Vector2(x, z), turn))


static func _thing(model: String, at: Vector2, turn: float) -> Dictionary:
	return {"model": model, "at": [at.x, at.y], "turn": turn}
