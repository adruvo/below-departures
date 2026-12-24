class_name FlightColors
extends RefCounted
## Colors of flights. With the color-safe palette the flights take turns with a set that
## stays apart for all common kinds of color blindness. Symbols and codes never change.

## Okabe and Ito without the yellow that means a choice, then tones that stay apart from all others
## with every common kind of color blindness. As many as flights may be below at once.
const SAFE: PackedStringArray = [
	"e69f00",
	"56b4e9",
	"009e73",
	"0072b2",
	"d55e00",
	"cc79a7",
	"7a3b00",
	"1c2038",
	"ffc4cf",
	"094f69",
	"b1f758",
	"5c11a0",
	"460200",
	"9980fe",
	"feeec1",
	"8c5ee8",
	"a44c03",
	"560265",
	"003f36",
	"27ef8e",
	"690400",
	"14fdfd",
	"960157",
	"c8d710",
	"6d48d1",
	"e47602",
	"01b568",
	"fe7ad7",
	"3c038a",
	"3b39bd"
]

const DARK_INK: Color = Color("17140a")
const LIGHT_INK: Color = Color("f6f5f0")

## A setting of the player. After a change every airport needs [method Airport.refresh_look].
static var is_safe: bool = false


## Colors of the flights of an airport file, in its order.
static func all_of(flights: Array[Dictionary]) -> PackedColorArray:
	if is_safe:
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
	return DARK_INK if color.get_luminance() > 0.45 else LIGHT_INK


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
