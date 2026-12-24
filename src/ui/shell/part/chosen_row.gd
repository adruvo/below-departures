class_name ChosenRow
extends Control
## What leaves here, in one line at the top of the label: the plates of the flights, or words.

const PLATE: Vector2 = Vector2(90.0, 42.0)
const GAP: float = 9.0
const FONT_SIZE: int = 24

var _flights: Array[FlightNow] = []
var _words: String = ""
var _ink: Color = Tokens.INK


func _init() -> void:
	custom_minimum_size.y = PLATE.y
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_flights(flights: Array[FlightNow]) -> void:
	_flights = flights
	_words = ""
	queue_redraw()


func show_words(words: String, is_soft: bool = false) -> void:
	_flights = []
	_words = words
	_ink = Tokens.INK_SOFT if is_soft else Tokens.INK
	queue_redraw()


func text() -> String:
	return _words


func _draw() -> void:
	if _flights.is_empty():
		_write(_words, 0.0, _ink)
		return
	var fits: int = floori((size.x + GAP) / (PLATE.x + GAP))
	var shown: int = _flights.size() if _flights.size() <= fits else fits - 1
	for index: int in shown:
		var at: Vector2 = Vector2(index * (PLATE.x + GAP), 0.0)
		FlightBadge.draw(self, Rect2(at, PLATE), _flights[index], FONT_SIZE, true)
	if shown < _flights.size():
		_write("+%d" % (_flights.size() - shown), shown * (PLATE.x + GAP) + 6.0, Tokens.INK)


func _write(text_to_draw: String, x: float, ink: Color) -> void:
	var font: Font = get_theme_font(&"font", &"PaperLead")
	var line: TextLine = TextLine.new()
	line.add_string(text_to_draw, font, Tokens.TEXT_BIG)
	line.width = size.x - x
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.draw(get_canvas_item(), Vector2(x, (size.y - line.get_size().y) * 0.5), ink)
