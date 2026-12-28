class_name FlightBoard
extends RefCounted
## The flights of the day as typed rows, in the order in which they leave.

## Places in a row of SimWorld.board, see native/bridge/src/board.rs.
enum {ID, PHASE, GATE, FIRST, LAST, OPENS, CLOSES, PLANNED, CHECKED_IN, LOADED, LOST, DOOMED, HALL}

const TICKS: float = Airport.TICKS_PER_SECOND

var flights: Array[FlightNow] = []

var _airport: Airport
var _by_index: Dictionary[int, FlightNow] = {}
## The numbers of the last look, by flight.
var _rows: Dictionary[int, PackedInt32Array] = {}
var _moved: Dictionary[int, bool] = {}


func _init(airport: Airport) -> void:
	_airport = airport


func flight_of(index: int) -> FlightNow:
	return _by_index.get(index)


## A flight that may not be on the board: of a contract nobody signed, or of the day before.
func any_flight(index: int) -> FlightNow:
	if not _by_index.has(index):
		_by_index[index] = _introduce(index)
	return _by_index[index]


## Reads all rows. Says whether one of them is another than before.
func look() -> bool:
	var board: PackedInt32Array = _airport.sim.board()
	var width: int = SimWorld.board_row()
	var is_changed: bool = false
	var order: Array[FlightNow] = []
	for start: int in range(0, board.size(), width):
		var index: int = board[start]
		var row: PackedInt32Array = board.slice(start, start + width)
		if not _by_index.has(index):
			_by_index[index] = _introduce(index)
		var flight: FlightNow = _by_index[index]
		if _rows.get(index, PackedInt32Array()) != row:
			_rows[index] = row
			_write(flight, row)
			flight.stamp += 1
			is_changed = true
		order.append(flight)
	if order != flights:
		flights = order
		is_changed = true
	return is_changed


## Which flights the plan lets down. Says whether that is news.
func note_faults(faults: Array[Dictionary]) -> bool:
	var hit: Dictionary[int, bool] = {}
	for fault: Dictionary in faults:
		for index: int in Fields.list(fault, "flights"):
			hit[index] = true
	var is_changed: bool = false
	for flight: FlightNow in flights:
		if flight.has_fault != hit.has(flight.index):
			flight.has_fault = not flight.has_fault
			flight.stamp += 1
			is_changed = true
	return is_changed


## After a night, an order or another palette: what does not come with the rows.
func forget() -> void:
	_moved.clear()
	for change: Dictionary in Incidents.effects(_airport, "other_gate"):
		_moved[Fields.whole(change, "flight")] = true
	_rows.clear()
	for index: int in _by_index:
		_paint(_by_index[index])


func _introduce(index: int) -> FlightNow:
	var flight: FlightNow = FlightNow.new()
	var definition: Dictionary = _airport.flight_defs[index]
	flight.index = index
	flight.id = StringName(str(definition["code"]))
	flight.to = str(definition["to"])
	flight.symbol = _airport.flight_symbol(index)
	_paint(flight)
	return flight


func _paint(flight: FlightNow) -> void:
	flight.color = _airport.flight_color(flight.index)
	flight.ink = FlightColors.ink_on(flight.color)


func _write(flight: FlightNow, row: PackedInt32Array) -> void:
	if flight.hall != row[HALL] or flight.halls.is_empty():
		flight.hall = row[HALL]
		flight.halls = Halls.of_flight(_airport, flight.index, true, flight.hall)
	flight.phase = row[PHASE] as FlightNow.Phase
	flight.gate = row[GATE]
	flight.first_family = Doors.gates(_airport)
	flight.first_gate = row[FIRST]
	flight.last_gate = row[LAST]
	if flight.opens != row[OPENS] / TICKS or flight.opens_text.is_empty():
		flight.opens = row[OPENS] / TICKS
		flight.opens_text = _airport.clock_text(flight.opens)
	if flight.closes != row[CLOSES] / TICKS or flight.closes_text.is_empty():
		flight.closes = row[CLOSES] / TICKS
		flight.closes_text = _airport.clock_text(flight.closes)
	flight.planned = row[PLANNED]
	flight.checked_in = row[CHECKED_IN]
	flight.loaded = row[LOADED]
	flight.lost = row[LOST]
	flight.doomed = row[DOOMED]
	flight.fixed = _reason(flight)


func _reason(flight: FlightNow) -> StringName:
	if _moved.has(flight.index):
		return &"gate_fixed"
	if _airport.is_day():
		return &"not_now"
	return &"unknown" if flight.gate < 0 else &""
