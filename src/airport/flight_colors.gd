class_name FlightColors
extends RefCounted
## Colors of flights. With the color-safe palette the flights take turns with a set that
## stays apart for all common kinds of color blindness. Symbols and codes never change.

## Okabe and Ito, plus three tones that differ in lightness.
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
	"7a3b00"
]
## Suitcases before anybody read their tag.
const PLAIN: PackedStringArray = ["5b6470", "7a6f63", "4a5563", "8b8378", "66605a", "3f4a57"]


## Colors of the flights of an airport file, in its order.
static func all_of(flights: Array[Dictionary]) -> PackedColorArray:
	var result: PackedColorArray = PackedColorArray()
	for index: int in flights.size():
		var hex: String = str(flights[index]["color"])
		result.append(_free_safe_color(flights, result) if Palette.color_safe else Color(hex))
	return result


## Whether bags of both flights can be below at once.
static func meet(one: Dictionary, two: Dictionary) -> bool:
	var first: float = Fields.list(one, "checkin")[0]
	var second: float = Fields.list(two, "checkin")[0]
	return first < Fields.number(two, "close") and second < Fields.number(one, "close")


static func plain() -> PackedColorArray:
	var result: PackedColorArray = PackedColorArray()
	for hex: String in PLAIN:
		result.append(Color(hex).srgb_to_linear())
	return result


## Black or white, whichever can be read on the color.
static func ink_on(color: Color) -> Color:
	return Palette.ACCENT_TEXT if color.get_luminance() > 0.45 else Palette.TEXT


## The first safe color that no flight of the same hours has. `given` are the colors so far.
static func _free_safe_color(flights: Array[Dictionary], given: PackedColorArray) -> Color:
	var flight: int = given.size()
	for step: int in SAFE.size():
		var color: Color = Color(SAFE[(flight + step) % SAFE.size()])
		var is_free: bool = true
		for other: int in flight:
			if given[other] == color and meet(flights[flight], flights[other]):
				is_free = false
		if is_free:
			return color
	return Color(SAFE[flight % SAFE.size()])
