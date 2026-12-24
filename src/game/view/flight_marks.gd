class_name FlightMarks
extends ViewLayer
## Shows where the bags of one flight come down and which gate they belong to, while the player
## points at it on the board.

var _airport: Airport
var _hall: Marker = Marker.new()
var _gate: Marker = Marker.new()
## Where a flight would be put down.
var _offer: Marker = Marker.new()


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	add_child(_hall)
	add_child(_gate)
	add_child(_offer)


## -1 for no flight.
func point_out(flight: int) -> void:
	_hall.visible = false
	_gate.visible = false
	for state: Dictionary in _airport.sim.flights():
		if Fields.whole(state, "id") != flight:
			continue
		var color: Color = _airport.flight_color(flight)
		var hall: Vector2i = _airport.source_cell(Fields.whole(state, "hall"))
		_hall.show_over(Rect2i(hall, Vector2i.ONE).grow(1), color)
		if Fields.flag(state, "is_known"):
			var gate: Vector2i = _airport.chute_cell(Fields.whole(state, "stand"))
			_gate.show_over(Rect2i(gate, Vector2i.ONE).grow(1), color)


## The gate that a carried flight would get, in the colour of alarm where it cannot stand. -1 for
## none.
func offer(gate: int, flight: int, is_possible: bool) -> void:
	_offer.visible = false
	if gate >= 0:
		var color: Color = _airport.flight_color(flight) if is_possible else Palette.ALARM
		_offer.show_over(Rect2i(_airport.chute_cell(gate), Vector2i.ONE).grow(1), color)


func hall_mark() -> Marker:
	return _hall
