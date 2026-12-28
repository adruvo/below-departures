class_name FlightLine
extends Button
## One flight on the whole board: when it leaves, where to, from which hall to which gate, what it
## does and how full it is.

const HEIGHT: float = 44.0
const FLAP: float = 32.0
const TO_CELLS: int = 16
const STATUS_CELLS: int = 13
const BAR: Rect2 = Rect2(1044.0, 16.0, 92.0, 12.0)
const PLATE: Rect2 = Rect2(126.0, 6.0, 78.0, 32.0)
## Titles of the columns and where they begin.
const COLUMNS: Dictionary[String, float] = {
	"BOARD_TIME": 0.0,
	"BOARD_FLIGHT": 126.0,
	"BOARD_TO": 232.0,
	"BOARD_HALL": 592.0,
	"BOARD_GATE": 654.0,
	"BOARD_STATUS": 748.0,
	"BOARD_LOADED": 1044.0,
}

var flight: FlightNow

var _reader: AirportReader
var _stamp: int = -1
var _time: FlapText
var _to: FlapText
var _status: FlapText
var _plate: StyleBoxFlat


static func create(reader: AirportReader, new_flight: FlightNow) -> FlightLine:
	var line: FlightLine = FlightLine.new()
	line._reader = reader
	line.flight = new_flight
	line.theme_type_variation = &"CaseButton"
	line.custom_minimum_size = Vector2(FlightTable.WIDTH - 44.0, HEIGHT)
	line._time = line._flaps(5, "BOARD_TIME")
	line._to = line._flaps(TO_CELLS, "BOARD_TO")
	line._status = line._flaps(STATUS_CELLS, "BOARD_STATUS")
	return line


func refresh() -> void:
	_status.show_text(status_text())
	_status.ink = Tokens.bad_light() if flight.is_in_trouble() else Tokens.CREAM
	if flight.stamp == _stamp:
		return
	_stamp = flight.stamp
	_plate = MaterialStyles.box(flight.color, 5)
	_time.show_text(flight.closes_text)
	_to.show_text(flight.to)
	modulate.a = 0.5 if flight.phase == FlightNow.Phase.GONE else 1.0
	accessibility_name = "%s %s %s" % [flight.id, flight.closes_text, flight.to]
	queue_redraw()


func status_text() -> String:
	var ending: String = "_HOME" if flight.is_homeward() else ""
	match flight.phase:
		FlightNow.Phase.GONE:
			return tr("FLIGHT_GONE" + ending)
		FlightNow.Phase.CLOSED:
			return tr("FLIGHT_CLOSED" + ending)
		FlightNow.Phase.OPEN:
			var left: float = _reader.seconds_to(flight)
			if left < FlightStatus.CLOSING_SECONDS:
				return "%s %d" % [tr("FLIGHT_CLOSING" + ending), ceili(left)]
			return tr("FLIGHT_OPEN" + ending)
	if flight.checked_in > 0:
		return tr("FLIGHT_CHECKIN")
	return tr("FLIGHT_FROM" + ending).format({"time": flight.opens_text})


func _flaps(cells: int, column: String) -> FlapText:
	var flaps: FlapText = FlapText.create(cells, FLAP)
	add_child(flaps)
	flaps.position = Vector2(COLUMNS[column], (HEIGHT - FLAP) * 0.5)
	flaps.size = flaps.custom_minimum_size
	return flaps


func _draw() -> void:
	draw_style_box(_plate, PLATE)
	var symbol: Rect2 = Rect2(PLATE.position + Vector2(7.0, 5.0), Vector2(22.0, 22.0))
	draw_texture_rect(Symbols.of(flight.symbol), symbol, false, flight.ink)
	var font: Font = get_theme_font(&"font", &"TagCode")
	_write(font, PLATE.position + Vector2(35.0, 24.0), String(flight.id), 21, flight.ink)
	var mono: Font = get_theme_font(&"font", &"CaseNumber")
	_write(mono, Vector2(COLUMNS["BOARD_HALL"], 30.0), flight.halls, 24, Tokens.CREAM)
	var ink: Color = Tokens.CREAM if flight.gate >= 0 else Tokens.CREAM_DIM
	_write(mono, Vector2(COLUMNS["BOARD_GATE"], 30.0), flight.gate_text(), 24, ink)
	draw_style_box(MaterialStyles.box(Tokens.CASE_EDGE, 6), BAR)
	var filled: Rect2 = BAR
	filled.size.x = maxf(BAR.size.x * minf(flight.share(), 1.0), BAR.size.y)
	if flight.loaded > 0:
		draw_style_box(MaterialStyles.box(Tokens.CREAM, 6), filled)
	if flight.at_risk() > 0:
		var at: Vector2 = Vector2(BAR.end.x + 8.0, 29.0)
		_write(font, at, "-%d" % flight.at_risk(), 19, Tokens.bad_light())


func _write(font: Font, at: Vector2, text: String, font_size: int, ink: Color) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
