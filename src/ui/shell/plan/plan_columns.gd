class_name PlanColumns
extends RefCounted
## Where the columns of tomorrow's list begin and how wide they are: as wide as their words in this
## language, no wider. A hand that builds only needs to know from which hall to which gate.

enum { TIME, PLATE, TO, HALL, GATE }

const TITLES: PackedStringArray = [
	"BOARD_TIME", "BOARD_FLIGHT", "BOARD_TO", "BOARD_HALL", "BOARD_GATE"
]
const LEAST: PackedFloat32Array = [70.0, 82.0, 120.0, 38.0, 54.0]
const GAP: float = 16.0
const EDGE: float = 4.0
## Between the gates a flight may get and the box around them, both sides together.
const BESIDE_GATE: float = 14.0
const MOST_TO: float = 200.0
## Room for the sign of a flight whose bags do not get there.
const SIGN: float = 28.0

var starts: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var widths: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var total: float = 0.0
var is_narrow: bool = false
## The flights of a board of the Model Room go nowhere.
var _has_places: bool = true


func fit(flights: Array[FlightNow], control: Control, narrow: bool) -> void:
	is_narrow = narrow
	_has_places = flights.is_empty() or flights.any(_goes_somewhere)
	var small: Font = control.get_theme_font(&"font", &"PaperTiny")
	var body: Font = control.get_theme_font(&"font", &"PaperSmall")
	var mono: Font = control.get_theme_font(&"font", &"PaperNumber")
	var at: float = EDGE
	for column: int in TITLES.size():
		if not has(column):
			starts[column] = 0.0
			widths[column] = 0.0
			continue
		var width: float = maxf(
			LEAST[column], _width(small, control.tr(TITLES[column]), Tokens.TEXT_TINY)
		)
		for flight: FlightNow in flights:
			if column == TO:
				var words: float = _width(body, flight.where(), Tokens.TEXT) + SIGN
				width = maxf(width, minf(words, MOST_TO))
			elif column == HALL:
				width = maxf(width, _width(mono, flight.halls, Tokens.TEXT))
			elif column == GATE and flight.gate < 0:
				var range_width: float = _width(mono, flight.gate_text(), Tokens.TEXT_SMALL)
				width = maxf(width, range_width + BESIDE_GATE)
		starts[column] = at
		widths[column] = ceilf(width)
		at += widths[column] + GAP
	total = at - GAP + EDGE


func has(column: int) -> bool:
	if column == TO and not _has_places:
		return false
	return not is_narrow or column in [PLATE, HALL, GATE]


static func _goes_somewhere(flight: FlightNow) -> bool:
	return not flight.to.is_empty()


static func _width(font: Font, text: String, font_size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
