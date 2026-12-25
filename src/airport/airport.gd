class_name Airport
extends RefCounted
## One airport of a career: the simulation plus the data that only views need. Every change goes
## through `order`, everything that happened comes out as signals.

## Parts were placed, removed or configured.
signal machine_changed
## Money, stamps, contracts or the day changed.
signal books_changed
## Contracts, hours or the floor are others tonight, see [method _read_tonight].
signal turned
## One event of the simulation, see native/sim/src/event.rs.
signal happened(event: Dictionary)
## A bug has stopped the simulation for good, see `has_broken_down`.
signal broke_down

const TICKS_PER_SECOND: int = 20
## Mistakes in the machine are looked for this often while the airport is open.
const FAULT_TICKS: int = 10
## How old the list of flights on the boards may be.
const FLIGHT_TICKS: int = 5
## Commands that change the machine; undo and redo may do either.
const MACHINE_ORDERS: PackedStringArray = ["edit", "configure", "undo", "redo"]
## Commands that turn a career by a calendar to other hours, wishes or rules.
const CARD_ORDERS: PackedStringArray = ["sign_contract", "sign_for", "refuse", "hear_news"]

## Where an opening leads, by the way its bags go.
const OUTWARDS: Dictionary[String, Vector2] = {
	"east": Vector2.LEFT, "west": Vector2.RIGHT, "north": Vector2.DOWN, "south": Vector2.UP
}

## Why the last save was refused: a word, and in brackets what a report needs (sim LoadError).
static var refusal: String = ""

var id: String
var sim: SimWorld = SimWorld.new()
## The airport as the rules know it, see sim.map.
var map: Dictionary
var size: Vector2i
## 1, or 2 with a deck above the floor.
var floors: int = 1
var flight_defs: Array[Dictionary] = []
var airlines: Dictionary

var _colors: PackedColorArray = PackedColorArray()
var _faults: Array[Dictionary] = []
## Machine and time for which `_faults` was asked.
var _faults_of: Vector2i = Vector2i(-1, -1)
var _flights: Array[Dictionary] = []
var _flights_of: Vector3i = -Vector3i.ONE
var _changes: int = 0
## Whether everybody knows that it has broken down.
var _is_told: bool = false


## Opens an airport from a save, or fresh when `saved` is empty. Null when the save does not
## fit this version, see `refusal`; the caller decides what to tell the player.
static func open(airport_id: String, sim_seed: int, saved: String = "") -> Airport:
	var airport: Airport = _bare(airport_id)
	if not airport._begin(sim_seed, saved):
		return null
	airport.refresh_look()
	return airport


## Whether the save that was refused waits for an update of the game.
static func is_from_newer_game() -> bool:
	return refusal.begins_with("too_new")


## An airport nobody plays, only its content.
static func content_of(airport_id: String) -> SimWorld:
	return _bare(airport_id).sim


## An airport around a simulation that has begun already.
static func around(world: SimWorld, airport_id: String) -> Airport:
	var airport: Airport = Airport.new()
	airport.id = airport_id
	airport.sim = world
	airport._read_map()
	airport.refresh_look()
	return airport


## Where the schedule of a day is played.
static func daily_id(date: int) -> String:
	return SimWorld.daily_airport(date, ContentFiles.text(Catalog.FILE))


## The schedule of a day from the start, or as it was left. Null when that cannot be read.
static func open_daily(date: int, saved: String = "") -> Airport:
	var airport: Airport = _bare(daily_id(date))
	airport.sim.deal("daily", date)
	airport._read_map()
	if not airport._begin(date, saved):
		return null
	airport.refresh_look()
	return airport


## Builds the machine of a code of this airport in an empty hall, as much of it as can be paid, and
## sends every flight to the gate it had.
func rebuild(code: String) -> void:
	for command: Dictionary in sim.orders_of(code):
		order(command)


## Somebody's airport from its code, or null when it cannot be opened.
static func visit(code: String) -> Airport:
	var content: Dictionary = ShareCode.read(code, "airport")
	if content.has("problem"):
		return null
	var airport: Airport = _bare(str(content["airport"]))
	if not airport.sim.visit(code, randi()).is_empty():
		return null
	airport._read_map()
	airport.refresh_look()
	return airport


static func _bare(airport_id: String) -> Airport:
	var airport: Airport = Airport.new()
	airport.id = airport_id
	var problem: String = airport.sim.read_content(airport_id, ContentFiles.text)
	assert(problem.is_empty(), problem)
	airport._read_map()
	return airport


## Starts from a save, or from the seed when there is none.
func _begin(sim_seed: int, saved: String) -> bool:
	refusal = ""
	if saved.is_empty():
		sim.begin(sim_seed)
	else:
		refusal = sim.resume(saved)
	_read_tonight()
	return refusal.is_empty()


## Gives an order. Returns "" when it was carried out, else the reason (see CommandError).
func order(command: Dictionary) -> String:
	var problem: String = sim.apply(command)
	if not _is_well() or not problem.is_empty():
		return problem
	_changes += 1
	if CARD_ORDERS.has(str(command["do"])):
		_read_tonight()
	if MACHINE_ORDERS.has(str(command["do"])):
		machine_changed.emit()
	books_changed.emit()
	_pass_on_events()
	return ""


func run(steps: int) -> void:
	if _is_well():
		sim.step(steps)
	if _is_well():
		_pass_on_events()


func _is_well() -> bool:
	var is_well: bool = not has_broken_down()
	if not is_well and not _is_told:
		_is_told = true
		broke_down.emit()
	return is_well


## Whether a bug has stopped the simulation in the middle of something. Nothing in it can be trusted
## any more, and nothing moves again.
func has_broken_down() -> bool:
	return not sim.failure().is_empty()


func is_day() -> bool:
	return sim.is_day()


## Whether rules here can name a gate. On the first airport one kind of rule is enough.
func has_gate_rules() -> bool:
	return id != Catalog.airports()[0]


## Seconds since the airport opened this morning.
func now() -> float:
	return float(sim.now()) / TICKS_PER_SECOND


## Minutes since midnight on the clock in the hall.
func clock_minutes() -> int:
	return _minutes_at(now() if is_day() else 0.0)


## A moment of the day in seconds as "14:35".
func clock_text(seconds: float) -> String:
	var minutes: int = _minutes_at(seconds)
	return "%02d:%02d" % [int(minutes / 60.0), minutes % 60]


func contract(contract_id: String) -> Dictionary:
	var contracts: Array = map["contracts"]
	for entry: Dictionary in contracts:
		if entry["id"] == contract_id:
			return entry
	return {}


func flights_of(of_contract: Dictionary) -> Array[Dictionary]:
	var codes: Array = Fields.list(of_contract, "flights")
	return flight_defs.filter(
		func(flight: Dictionary) -> bool: return codes.has(flight["code"])
	)


func flight_index(code: String) -> int:
	for index: int in flight_defs.size():
		if flight_defs[index]["code"] == code:
			return index
	return -1


func flight_color(index: int) -> Color:
	return _colors[index]


func airline_color(index: int) -> Color:
	var airline: Dictionary = airlines[flight_defs[index]["airline"]]
	return Color(str(airline["color"]))


func flight_symbol(index: int) -> int:
	return Fields.whole(flight_defs[index], "symbol")


func chute_cell(stand: int) -> Vector2i:
	var place: Dictionary = Fields.list(map, "stands")[stand]
	return Fields.cell(place)


func source_cell(source: int) -> Vector2i:
	var place: Dictionary = Fields.list(map, "sources")[source]
	return Fields.cell(place)


## Somebody has changed `sim` without an order, a tool or a test: everybody looks again.
func tell_all() -> void:
	_changes += 1
	machine_changed.emit()
	books_changed.emit()


## Mistakes in the machine as it stands, see sim::cause::Fault.
func faults() -> Array[Dictionary]:
	var now: Vector2i = Vector2i(_changes, sim.now() / FAULT_TICKS)
	if now != _faults_of:
		_faults_of = now
		_faults.assign(sim.faults())
	return _faults


## All flights of the day for whoever looks again and again: asked for once in FLIGHT_TICKS, and
## after every order. Nobody writes into them.
func flights() -> Array[Dictionary]:
	var now: Vector3i = Vector3i(_changes, sim.now() / FLIGHT_TICKS, int(is_day()))
	if now != _flights_of:
		_flights_of = now
		_flights.assign(sim.flights())
	return _flights


## The mistake at a field, also anywhere on the machine that makes it. {} when all is well.
func fault_at(cell: Vector2i) -> Dictionary:
	var part: Dictionary = sim.part_at(cell)
	var home: Vector2i = cell if part.is_empty() else Fields.cell(part)
	for fault: Dictionary in faults():
		if Fields.cell(fault) == cell or Fields.cell(fault) == home:
			return fault
	return {}


## From an opening away from the machine: to the west for most check-in belts.
func outwards(source: int) -> Vector2:
	var place: Dictionary = Fields.list(map, "sources")[source]
	return OUTWARDS[str(place["dir"])]


## True for an opening to the apron, where bags of passengers who change planes come in.
func is_hatch(source: int) -> bool:
	var place: Dictionary = Fields.list(map, "sources")[source]
	return Fields.flag(place, "hatch")


## True for an opening that waits for a wing of the terminal: its desks come with the wing.
func is_wing(source: int) -> bool:
	return Fields.list(map, "works").any(
		func(work: Dictionary) -> bool:
			var gives: Dictionary = Fields.group(work, "gives")
			return gives["what"] == "wing" and Fields.whole(gives, "source") == source
	)


## The yard in the open that the hall goes around, without an area where there is none.
func court() -> Rect2:
	return Fields.area(Fields.list(map, "court")) if map.has("court") else Rect2()


func stand_count() -> int:
	return Fields.list(map, "stands").size()


func source_count() -> int:
	return Fields.list(map, "sources").size()


## Hands the colors to the simulation again, after the palette changed.
func refresh_look() -> void:
	_colors = FlightColors.all_of(flight_defs)
	var linear: PackedColorArray = PackedColorArray()
	var symbols: PackedInt32Array = PackedInt32Array()
	for index: int in flight_defs.size():
		linear.append(flight_color(index).srgb_to_linear())
		symbols.append(flight_symbol(index) - 1)
	sim.set_look(linear, symbols)


func _minutes_at(seconds: float) -> int:
	var clock: Array = Fields.list(map, "clock")
	var first: float = clock[0]
	var last: float = clock[1]
	return int(lerpf(first, last, clampf(seconds / Fields.number(map, "day_seconds"), 0.0, 1.0)))


func _pass_on_events() -> void:
	for event: Dictionary in sim.events():
		if event["type"] == "day_ended":
			_read_tonight()
		happened.emit(event)


## By a calendar the airport is another one every evening, see sim::evening::night.
func _read_tonight() -> void:
	if map.has("evenings"):
		_read_map()
		turned.emit()


func _read_map() -> void:
	map = sim.map()
	airlines = ContentFiles.parsed("airlines.json")
	size = Fields.cell(map, "size")
	if map.has("floors"):
		floors = Fields.whole(map, "floors")
	flight_defs.assign(Fields.list(map, "flights"))
