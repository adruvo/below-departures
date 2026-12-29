class_name HallBook
extends RefCounted
## What stands in front of the desks of every hall, and the wave of bags that comes of it.

## As in sim::upstairs::PLOTS.
const PLOTS: int = 2
## As in sim::upstairs::WAVE, in seconds.
const STEP: int = 10

var _airport: Airport
var _board: FlightBoard


func _init(airport: Airport, board: FlightBoard) -> void:
	_airport = airport
	_board = board


## Whether anything can be put there tonight.
func is_open(hall: int) -> bool:
	return not _airport.is_day() and not _airport.is_hatch(hall) and not _prices().is_empty()


## The hall whose bags come out of a field, or -1.
func at(cell: Vector2i) -> int:
	for hall: int in _airport.source_count():
		if _airport.source_cell(hall) == cell:
			return hall
	return -1


func title(hall: int) -> String:
	return Halls.title(_airport, hall)


## Everything there is tonight, what stands there among it.
func pieces(hall: int) -> Array[PieceNow]:
	var prices: Dictionary = _prices()
	var here: Array[PieceNow] = []
	for id: String in prices:
		var piece: PieceNow = PieceNow.new()
		piece.id = StringName(id)
		piece.title = TranslationServer.translate("PIECE_" + id.to_upper())
		piece.job = TranslationServer.translate("PIECE_%s_JOB" % id.to_upper())
		piece.job = piece.job.format({"hall": title(_next_hall(hall))})
		piece.cost = Fields.whole(prices, id)
		for stall: Dictionary in standing(hall):
			if str(stall["piece"]) == id:
				piece.is_up = true
				piece.flight = str(stall["flight"]) if stall.has("flight") else ""
		here.append(piece)
	return here


func free_plots(hall: int) -> int:
	return PLOTS - standing(hall).size()


## The names of what stands there, for the plate over the hall. Empty when nothing can stand there.
func words(hall: int) -> String:
	if not is_open(hall):
		return ""
	var names: PackedStringArray = []
	for stall: Dictionary in standing(hall):
		names.append(TranslationServer.translate("PIECE_" + str(stall["piece"]).to_upper()))
	return " + ".join(names) if not names.is_empty() else TranslationServer.translate("HALL_FREE")


## Bags of tomorrow, one number for every [constant STEP] seconds.
func wave(hall: int) -> PackedInt32Array:
	return _airport.sim.wave(hall)


## So many bags the first belt takes in one [constant STEP], 0 without a belt.
func belt_takes(hall: int) -> float:
	var way: Vector2i = Vector2i(-_airport.outwards(hall))
	var part: Dictionary = _airport.sim.part_at(_airport.source_cell(hall) + way)
	return Fields.number(part, "rate") * STEP / 60.0 if part.get("rate") != null else 0.0


## Those who check in here by the timetable, wherever a signpost sends them.
func flights(hall: int) -> Array[FlightNow]:
	var here: Array[FlightNow] = []
	for flight: FlightNow in _board.flights:
		if Fields.whole(_airport.flight_defs[flight.index], "source") == hall:
			here.append(flight)
	return here


## Everything that stands at the airport, with one piece of one hall put up, told another flight, or
## put away.
func with(hall: int, piece: PieceNow, is_up: bool, flight: String = "") -> Array:
	var all: Array = []
	for stall: Dictionary in _all():
		if Fields.whole(stall, "hall") != hall or str(stall["piece"]) != str(piece.id):
			all.append(stall)
	if is_up:
		var stall: Dictionary = {"hall": hall, "piece": str(piece.id)}
		if not flight.is_empty():
			stall["flight"] = flight
		all.append(stall)
	return all


func _next_hall(hall: int) -> int:
	for step: int in range(1, _airport.source_count()):
		var next: int = (hall + step) % _airport.source_count()
		if not _airport.is_hatch(next):
			return next
	return hall


## The pieces in front of one hall, as in sim::upstairs::Stall.
func standing(hall: int) -> Array:
	return _all().filter(
		func(stall: Dictionary) -> bool: return Fields.whole(stall, "hall") == hall
	)


func _all() -> Array:
	var books: Dictionary = _airport.sim.books()
	return Fields.list(books, "upstairs") if books.has("upstairs") else []


func _prices() -> Dictionary:
	return _airport.sim.pieces()
