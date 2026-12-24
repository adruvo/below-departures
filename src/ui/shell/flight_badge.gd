class_name FlightBadge
extends RefCounted
## Draws the colour, the symbol and the code of a flight, the same everywhere: these three together
## are the flight, for every pair of eyes.

const GAP: float = 7.0


static func draw(
	on: Control, place: Rect2, flight: FlightNow, font_size: int = 21, is_centred: bool = false
) -> void:
	on.draw_style_box(MaterialStyles.box(flight.color, 5), place)
	draw_code(on, place, flight, font_size, is_centred)


static func draw_code(
	on: Control, place: Rect2, flight: FlightNow, font_size: int, is_centred: bool
) -> void:
	var font: Font = on.get_theme_font(&"font", &"TagCode")
	var side: float = roundf(font_size * 1.05)
	var x: float = place.position.x + 8.0
	if is_centred:
		x = place.position.x + (place.size.x - width_of(on, flight, font_size)) * 0.5
	var middle: float = place.get_center().y
	var symbol: Rect2 = Rect2(roundf(x), roundf(middle - side * 0.5), side, side)
	on.draw_texture_rect(Symbols.of(flight.symbol), symbol, false, flight.ink)
	var at: Vector2 = Vector2(symbol.end.x + GAP, roundf(middle + font_size * 0.36))
	on.draw_string(
		font, at, String(flight.id), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, flight.ink
	)


## Symbol and code without the space around them.
static func width_of(on: Control, flight: FlightNow, font_size: int) -> float:
	var font: Font = on.get_theme_font(&"font", &"TagCode")
	var code: Vector2 = font.get_string_size(
		String(flight.id), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
	)
	return roundf(font_size * 1.05) + GAP + code.x
