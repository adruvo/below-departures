class_name HallBoardView
extends Node3D
## The big departures board in the terminal. Its letters turn over like those of the real ones, a
## few steps a second, whenever something about a flight changes.

## Where it stands in the terminal.
const AT: Vector3 = Vector3(-6.4, DayLight.LEVEL + 0.7, 1.05)
const ROWS: int = 5
const WIDTH: float = 9.4
const ROW: float = 0.56
const LETTERS: float = 0.4
const HEAD: float = 0.9
const RIM: float = 0.18
## Leans back, so that it can be read from above.
const TILT: float = -12.0
const FLIP_SECONDS: float = 0.045
const LOOK_SECONDS: float = 0.5
const TO_LETTERS: int = 12
const STATUS_LETTERS: int = 11
## Where the columns begin, from the left edge.
const TIME_AT: float = 0.3
const PLATE_AT: float = 1.75
const PLATE: Vector2 = Vector2(1.15, 0.46)
const TO_AT: float = 3.1
const GATE_AT: float = 6.05
const STATUS_AT: float = 6.75
const WHEEL: String = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:"


## A piece of text that turns letter by letter to what it shall say.
class Flaps:
	var label: Label3D
	var wanted: String = ""
	var shown: String = ""

	func say(text: String, length: int) -> void:
		wanted = text.to_upper().left(length).rpad(length)

	func turn(at_once: bool) -> void:
		if shown == wanted:
			return
		if at_once or shown.length() != wanted.length():
			shown = wanted
		else:
			var next: String = ""
			for index: int in wanted.length():
				next += _letter(shown[index], wanted[index])
			shown = next
		label.text = shown

	func _letter(now: String, goal: String) -> String:
		var from: int = WHEEL.find(now)
		if now == goal or WHEEL.find(goal) < 0 or from < 0:
			return goal
		# Two letters a step: the wheel is long and people are waiting.
		var to: int = WHEEL.find(goal)
		var left: int = posmod(to - from, WHEEL.length())
		return goal if left <= 3 else WHEEL[(from + 3) % WHEEL.length()]


class Row:
	var flight: int = -1
	var time: Flaps
	var to: Flaps
	var gate: Flaps
	var status: Flaps
	var plate: MeshInstance3D
	var paint: StandardMaterial3D
	var symbol: Sprite3D
	var code: Label3D

	func flaps() -> Array[Flaps]:
		return [time, to, gate, status]


var _airport: Airport
var _rows: Array[Row] = []
var _until_look: float = 0.0
var _until_flip: float = 0.0
var _mono: Font = ThemeDB.get_project_theme().get_font(&"font", &"SignNumber")


## `at` is the middle of its lower edge. It looks to the south.
func set_up(airport: Airport, at: Vector3) -> void:
	_airport = airport
	position = at
	rotation_degrees.x = TILT
	var height: float = ROWS * ROW + HEAD
	var size: Vector2 = Vector2(WIDTH, height)
	_box(size + Vector2.ONE * RIM * 2.0, height * 0.5)
	var title: Label3D = _text("BOARD_TODAY", TIME_AT, height - HEAD * 0.52, 0.52)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	title.modulate = Palette.TEXT
	title.font = Prop.get_font()
	for index: int in ROWS:
		_rows.append(_new_row(height - HEAD - (index + 0.5) * ROW))
	refresh()


func move(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		refresh()
	_until_flip -= delta
	if _until_flip <= 0.0:
		_until_flip = FLIP_SECONDS
		for row: Row in _rows:
			for flaps: Flaps in row.flaps():
				flaps.turn(Juice.reduced_motion)


## The next flights, the first one on top. Those that have left make room.
func refresh() -> void:
	var coming: Array[Dictionary] = []
	for state: Dictionary in _airport.flights():
		if state["phase"] != "gone":
			coming.append(state)
	coming.sort_custom(
		func(one: Dictionary, two: Dictionary) -> bool:
			return Fields.whole(one, "close") < Fields.whole(two, "close")
	)
	for index: int in ROWS:
		_show(_rows[index], coming[index] if index < coming.size() else {})


## What row `index` will say once its letters stand still.
func row_text(index: int) -> String:
	var row: Row = _rows[index]
	return "%s %s %s %s" % [row.time.wanted, row.to.wanted, row.gate.wanted, row.status.wanted]


func _show(row: Row, state: Dictionary) -> void:
	row.plate.visible = not state.is_empty()
	row.symbol.visible = row.plate.visible
	row.code.visible = row.plate.visible
	if state.is_empty():
		row.time.say("", 5)
		row.to.say("", TO_LETTERS)
		row.gate.say("", 2)
		row.status.say("", STATUS_LETTERS)
		return
	row.flight = Fields.whole(state, "id")
	var flight: Dictionary = _airport.flight_defs[row.flight]
	var close: float = Fields.number(state, "close") / Airport.TICKS_PER_SECOND
	row.time.say(_airport.clock_text(close), 5)
	row.to.say(str(flight["to"]), TO_LETTERS)
	var is_known: bool = Fields.flag(state, "is_known")
	row.gate.say(str(Fields.whole(state, "stand") + 1).lpad(2) if is_known else " ?", 2)
	row.status.say(FlightStatus.text(_airport, state), STATUS_LETTERS)
	row.status.label.modulate = StatusInk.of(FlightStatus.tone(_airport, state))
	var color: Color = _airport.flight_color(row.flight)
	row.paint.albedo_color = color
	row.symbol.texture = Symbols.of(_airport.flight_symbol(row.flight))
	row.symbol.modulate = FlightColors.ink_on(color)
	row.code.text = str(flight["code"])
	row.code.modulate = FlightColors.ink_on(color)


func _new_row(y: float) -> Row:
	var row: Row = Row.new()
	row.time = _flaps(TIME_AT, y)
	row.to = _flaps(TO_AT, y)
	row.gate = _flaps(GATE_AT, y)
	row.status = _flaps(STATUS_AT, y)
	var left: float = PLATE_AT - WIDTH * 0.5
	row.plate = SignParts.plate(self, 0.0, PLATE, Palette.SURFACE)
	row.plate.position = Vector3(left + PLATE.x * 0.5, y, 0.16)
	row.paint = row.plate.material_override
	row.paint.no_depth_test = false
	row.paint.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	var middle: Vector3 = Vector3(left + PLATE.y * 0.5 + 0.03, y, 0.18)
	row.symbol = SignParts.picture(self, Symbols.of(1), middle, PLATE.y * 0.86, Palette.TEXT)
	row.symbol.no_depth_test = false
	row.code = Prop.text(self, "", Vector3(left + 0.8, y - 0.02, 0.18), 0.34)
	return row


func _flaps(x: float, y: float) -> Flaps:
	var flaps: Flaps = Flaps.new()
	flaps.label = _text("", x, y, LETTERS)
	return flaps


func _text(words: String, x: float, y: float, height: float) -> Label3D:
	var label: Label3D = Prop.text(self, words, Vector3(x - WIDTH * 0.5, y, 0.17), height)
	label.font = _mono
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _box(size: Vector2, middle: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(size.x, size.y, 0.28)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.position.y = middle
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Palette.BACKGROUND_DEEP
	paint.roughness = 0.5
	node.material_override = paint
	add_child(node)
