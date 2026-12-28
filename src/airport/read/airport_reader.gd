class_name AirportReader
extends RefCounted
## What the interface knows about an airport: typed objects, written into again and again. It looks
## a few times a second and at one thing in a frame, so that a big airport never pays for all at
## once. Whoever shows something listens to [signal changed] and asks no more than that.

## One of the names below is out of date on every screen.
signal changed(what: StringName)

const FLIGHTS: StringName = &"flights"
const TILL: StringName = &"till"
const SHOP: StringName = &"shop"
const POWER: StringName = &"power"
const WORRIES: StringName = &"worries"
const MACHINE: StringName = &"machine"
const CALLS: StringName = &"calls"
const WISHES: StringName = &"wishes"
## The advice of the report has come.
const ADVICE: StringName = &"advice"

## Seconds between two looks.
const EVERY: Dictionary[StringName, float] = {
	FLIGHTS: 0.25,
	TILL: 0.2,
	POWER: 0.25,
	WORRIES: 0.5,
	SHOP: INF,
	MACHINE: INF,
	CALLS: 0.25,
	WISHES: 0.5
}

var clock: ClockNow = ClockNow.new()
var till: TillNow = TillNow.new()
var power: PowerNow = PowerNow.new()
var machine: MachineNow = MachineNow.new()
var shop: PartShop
var board: FlightBoard
var gates: GateBook
var parts: PartBook
var worries: Worries
var reports: ReportBook
var contracts: ContractBook
var evening: EveningBook
var works: WorksBook
var shelf: ShelfBook
var plans: PlanBook
var calls: CallBook
var shift: ShiftBook
var halls: HallBook

var _airport: Airport
var _left: Dictionary[StringName, float] = {}
## The till as it was read last.
var _numbers: PackedInt32Array = PackedInt32Array()
## Prices and the number of parts that are left may be others.
var _is_shop_stale: bool = true
var _looks: Dictionary[StringName, Callable] = {
	FLIGHTS: _look_at_flights,
	TILL: _look_at_till,
	SHOP: _look_at_shop,
	POWER: _look_at_power,
	WORRIES: _look_at_worries,
	MACHINE: _look_at_machine,
	CALLS: _look_at_calls,
	WISHES: _look_at_wishes,
}


func _init(airport: Airport) -> void:
	_airport = airport
	shop = PartShop.new(airport)
	board = FlightBoard.new(airport)
	gates = GateBook.new(airport)
	parts = PartBook.new(airport, board)
	worries = Worries.new(airport)
	evening = EveningBook.new(airport, board)
	shelf = ShelfBook.new(airport)
	reports = ReportBook.new(airport, board, evening, shelf)
	contracts = ContractBook.new(airport, board)
	works = WorksBook.new(airport)
	plans = PlanBook.new(airport)
	calls = CallBook.new(airport)
	shift = ShiftBook.new(airport)
	halls = HallBook.new(airport, board)
	till.goal = Fields.whole(airport.map, "goal")
	airport.books_changed.connect(_on_books_changed)
	airport.happened.connect(_on_event)
	look_at_all()


func flights() -> Array[FlightNow]:
	return board.flights


## Seconds until the door of a flight closes, or opens while it is shut.
func seconds_to(flight: FlightNow) -> float:
	var next: float = flight.opens if flight.phase < FlightNow.Phase.OPEN else flight.closes
	return maxf(next - clock.seconds, 0.0)


## Once a frame.
func look(delta: float) -> void:
	_look_at_clock()
	var latest: StringName = &""
	for what: StringName in _left:
		_left[what] -= delta
		if _left[what] <= 0.0 and (latest.is_empty() or _left[what] < _left[latest]):
			latest = what
	if not latest.is_empty():
		_left[latest] = EVERY[latest]
		_looks[latest].call()


## Everything at once, for the first picture and after another palette or language.
func look_at_all() -> void:
	_is_shop_stale = true
	board.forget()
	worries.forget()
	calls.now = null
	_look_at_clock()
	for what: StringName in _looks:
		_left[what] = EVERY[what]
		_looks[what].call()
		changed.emit(what)


func _look_at_clock() -> void:
	clock.is_day = _airport.is_day()
	clock.seconds = _airport.now() if clock.is_day else 0.0
	clock.minutes = _airport.clock_minutes()


func _look_at_till() -> void:
	var numbers: PackedInt32Array = _airport.sim.till()
	if numbers == _numbers:
		return
	_numbers = numbers
	till.money = numbers[0]
	till.stamps = numbers[1]
	till.met = numbers[2]
	clock.day = numbers[3]
	till.is_endless = numbers[4] > 0
	works.look(till, numbers[6], numbers[7] > 0)
	changed.emit(TILL)
	_left[SHOP] = 0.0


func _look_at_shop() -> void:
	shop.look(_is_shop_stale, till.money)
	_is_shop_stale = false
	changed.emit(SHOP)


func _look_at_flights() -> void:
	if board.look():
		changed.emit(FLIGHTS)


func _look_at_worries() -> void:
	var faults: Array[Dictionary] = _airport.faults()
	if board.note_faults(faults):
		changed.emit(FLIGHTS)
	if worries.look(power, faults):
		changed.emit(WORRIES)


func _look_at_power() -> void:
	var fuse: Dictionary = _airport.sim.fuse()
	var before: Array = [power.limit, power.draw, power.heat, power.dark]
	power.limit = Fields.whole(fuse, "limit")
	power.draw = Fields.whole(fuse, "draw" if clock.is_day else "peak")
	power.heat = Fields.number(fuse, "heat") / 1000.0
	power.dark = Fields.number(fuse, "dark")
	if before != [power.limit, power.draw, power.heat, power.dark]:
		changed.emit(POWER)


func _look_at_machine() -> void:
	machine.can_undo = _airport.sim.can_undo()
	machine.can_redo = _airport.sim.can_redo()
	changed.emit(MACHINE)


func _look_at_calls() -> void:
	if calls.look(till.money):
		changed.emit(CALLS)


func _look_at_wishes() -> void:
	if evening.look():
		changed.emit(WISHES)


## An order may change anything. The next frames look, one after another.
func _on_books_changed() -> void:
	_is_shop_stale = true
	board.forget()
	for what: StringName in _left:
		_left[what] = 0.0


func _on_event(event: Dictionary) -> void:
	if event["type"] in ["day_started", "day_ended"]:
		_on_books_changed()
