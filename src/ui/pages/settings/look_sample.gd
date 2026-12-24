class_name LookSample
extends Control
## What the flights, good and bad look like with the settings as they are now.

const TAG: Vector2 = Vector2(92.0, 40.0)
const GAP: float = 10.0
const FLIGHTS: PackedStringArray = ["AF", "GV", "CC", "HR"]
const COLORS: PackedStringArray = ["e8505b", "3fa7d6", "7b5ea7", "4f9d69"]
const SIGN: float = 26.0

var _flights: Array[FlightNow] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in FLIGHTS.size():
		var flight: FlightNow = FlightNow.new()
		flight.id = FLIGHTS[index]
		flight.symbol = index + 1
		_flights.append(flight)
	var signs: float = 2.0 * (SIGN + GAP)
	custom_minimum_size = Vector2(FLIGHTS.size() * (TAG.x + GAP) + signs, TAG.y)
	refresh()


func refresh() -> void:
	for index: int in _flights.size():
		_flights[index].color = Color(
			FlightColors.SAFE[index] if Palette.color_safe else COLORS[index]
		)
		_flights[index].ink = FlightColors.ink_on(_flights[index].color)
	queue_redraw()


func _draw() -> void:
	var at: Vector2 = Vector2.ZERO
	for flight: FlightNow in _flights:
		FlightBadge.draw(self, Rect2(at, TAG), flight)
		at.x += TAG.x + GAP
	at.y = (TAG.y - SIGN) * 0.5
	draw_texture_rect(Ui.icon("check"), Rect2(at, Vector2.ONE * SIGN), false, Tokens.good())
	at.x += SIGN + GAP
	draw_texture_rect(Ui.icon("warning"), Rect2(at, Vector2.ONE * SIGN), false, Tokens.bad())
