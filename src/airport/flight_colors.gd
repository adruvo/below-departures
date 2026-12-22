class_name FlightColors
extends RefCounted
## Colors of flights. With the color-safe palette the flights take turns with a set that
## stays apart for all common kinds of color blindness. Symbols and codes never change.

## Okabe and Ito, plus five tones that differ in lightness. As many as
## flights may be below at once.
const SAFE: PackedStringArray = [
	"e69f00",
	"56b4e9",
	"009e73",
	"f0e442",
	"0072b2",
	"d55e00",
	"cc79a7",
	"f4f4f4",
	"5a5a5a",
	"7a3b00",
	"1c2038",
	"ffc4cf"
]


## Colors of the flights of an airport file, in its order.
static func all_of(flights: Array[Dictionary]) -> PackedColorArray:
	if Palette.color_safe:
		return _safe_colors(flights)
	var result: PackedColorArray = PackedColorArray()
	for flight: Dictionary in flights:
		result.append(Color(str(flight["color"])))
	return result


## Whether bags of both flights can be below at once.
static func meet(one: Dictionary, two: Dictionary) -> bool:
	var first: float = Fields.list(one, "checkin")[0]
	var second: float = Fields.list(two, "checkin")[0]
	return first < Fields.number(two, "close") and second < Fields.number(one, "close")


## Black or white, whichever can be read on the color.
static func ink_on(color: Color) -> Color:
	return Palette.ACCENT_TEXT if color.get_luminance() > 0.45 else Palette.TEXT


## Given out in the order of the check-ins. Then a color is always free as long as no more
## flights than colors are below at once.
static func _safe_colors(flights: Array[Dictionary]) -> PackedColorArray:
	var order: Array = range(flights.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _start(flights[a]) < _start(flights[b]))
	var result: PackedColorArray = PackedColorArray()
	result.resize(flights.size())
	var done: PackedInt32Array = PackedInt32Array()
	for flight: int in order:
		var taken: PackedStringArray = PackedStringArray()
		for other: int in done:
			if meet(flights[flight], flights[other]):
				taken.append(result[other].to_html(false))
		result[flight] = Color(_free_color(done.size(), taken))
		done.append(flight)
	return result


static func _free_color(turn: int, taken: PackedStringArray) -> String:
	for step: int in SAFE.size():
		var color: String = SAFE[(turn + step) % SAFE.size()]
		if not taken.has(color):
			return color
	return SAFE[turn % SAFE.size()]


static func _start(flight: Dictionary) -> float:
	return Fields.list(flight, "checkin")[0]
