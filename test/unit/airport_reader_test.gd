extends GdUnitTestSuite

## The interface asks the reader and nobody else, so it has to say what the simulation says.

var _airport: Airport
var _read: AirportReader
var _told: Array[StringName] = []


func before_test() -> void:
	_airport = Airport.open("puddleton", 7)
	_read = AirportReader.new(_airport)
	_told = []
	_read.changed.connect(func(what: StringName) -> void: _told.append(what))


## Every look is over after so many frames.
func _look() -> void:
	for frame: int in 20:
		_read.look(0.1)


func test_clock_and_till() -> void:
	var clock: ClockNow = _read.clock
	var till: TillNow = _read.till
	assert_bool(clock.is_day).is_false()
	assert_int(clock.day).is_equal(1)
	assert_int(till.money).is_equal(_airport.sim.money())
	assert_int(_read.till.goal).is_equal(Fields.whole(_airport.map, "goal"))
	_airport.order({"do": "open_day"})
	_airport.run(20 * 30)
	_look()
	assert_bool(_read.clock.is_day).is_true()
	assert_float(_read.clock.seconds).is_equal_approx(30.0, 0.1)
	assert_str(_read.clock.text()).is_equal(_airport.clock_text(_airport.now()))


func test_flights_say_what_the_simulation_says() -> void:
	BotPlayer.prepare(_airport)
	_airport.order({"do": "open_day"})
	_airport.run(20 * 100)
	_look()
	var states: Array[Dictionary] = _airport.flights()
	var board: FlightBoard = _read.board
	assert_int(_read.flights().size()).is_equal(states.size())
	for state: Dictionary in states:
		var flight: FlightNow = board.flight_of(Fields.whole(state, "id"))
		assert_int(flight.loaded).is_equal(Fields.whole(state, "loaded"))
		assert_int(flight.planned).is_equal(Fields.whole(state, "planned"))
		assert_int(flight.gate).is_equal(Fields.whole(state, "stand"))
		assert_int(flight.hall).is_equal(Fields.whole(state, "hall"))
		var phase: String = FlightNow.Phase.find_key(flight.phase)
		assert_str(phase.to_lower()).is_equal(str(state["phase"]))
		var closes: float = Fields.number(state, "close") / Airport.TICKS_PER_SECOND
		assert_str(flight.closes_text).is_equal(_airport.clock_text(closes))
	var times: Array = _read.flights().map(func(flight: FlightNow) -> float: return flight.closes)
	var sorted_times: Array = times.duplicate()
	sorted_times.sort()
	assert_array(times).is_equal(sorted_times)


func test_only_what_changed_is_told() -> void:
	_look()
	_told.clear()
	_look()
	assert_array(_told).is_empty()
	var flight: FlightNow = _read.flights()[0]
	var stamp: int = flight.stamp
	_look()
	assert_int(flight.stamp).is_equal(stamp)


func test_a_flight_without_a_way_is_in_trouble() -> void:
	_airport.order({"do": "open_day"})
	_look()
	(
		assert_array(_read.flights().filter(func(f: FlightNow) -> bool: return f.has_fault))
		. is_not_empty()
	)
	var worries: Worries = _read.worries
	assert_object(worries.worst).is_not_null()
	assert_str(_read.worries.worst.title).is_not_empty()


func test_a_queue_is_named_with_its_bags() -> void:
	assert_str(_airport.order({"do": "edit", "remove": [[7, 5]], "place": []})).is_empty()
	_airport.order({"do": "open_day"})
	_airport.run(20 * 45)
	_look()
	var queues: Array[WorryNow] = _read.worries.list.filter(
		func(worry: WorryNow) -> bool: return worry.kind == WorryNow.Kind.QUEUE
	)
	assert_array(queues).is_not_empty()
	for queue: WorryNow in queues:
		assert_str(queue.detail).contains(str(queue.bags))
		assert_bool(queue.has_place()).is_true()
		assert_bool(queue.reads_like(queue)).is_true()
	if not queues.is_empty():
		assert_bool(queues[0].reads_like(null)).is_false()


func test_the_shop_groups_every_part_there_is() -> void:
	var kinds: Array[String] = []
	for id: StringName in PartShop.GROUPS:
		for kind: String in PartShop.GROUPS[id]:
			kinds.append(kind)
	kinds.sort()
	var all: Array = Array(PartCatalog.kinds())
	all.sort()
	assert_array(kinds).is_equal(all)
	assert_bool(_read.shop.has_part("belt")).is_true()
	var belt: PartForSale = _read.shop.part_of("belt")
	assert_bool(belt.is_affordable).is_true()
	assert_int(belt.price).is_equal(PartCatalog.price(_airport, "belt"))
	assert_object(_read.shop.group_of("belt")).is_equal(_read.shop.group_number(1))
	assert_str(_read.shop.group_number(1).title()).is_equal("GROUP_BELTS")


func test_orders_say_why_not() -> void:
	var orders: Orders = Orders.new(_airport)
	assert_str(String(orders.undo())).is_equal("nothing_to_undo")
	assert_str(tr(Orders.words(&"nothing_to_undo"))).is_equal(tr("ERROR_NOTHING_TO_UNDO"))
	assert_str(String(orders.open_day())).is_empty()
	assert_str(String(orders.can_move_flight(0, 1))).is_equal("stand_taken")
	assert_str(String(orders.move_flight(0, 1))).is_equal("stand_taken")
	assert_str(String(orders.redo())).is_not_empty()
	_look()
	var machine: MachineNow = _read.machine
	assert_bool(machine.can_undo).is_false()
	var power: PowerNow = _read.power
	assert_float(power.dark).is_equal(0.0)


func test_a_gate_nobody_knows_yet() -> void:
	var flight: FlightNow = FlightNow.new()
	assert_str(flight.gate_text()).is_equal("?")
	flight.first_gate = 3
	flight.last_gate = 5
	assert_str(flight.gate_text()).is_equal("4-6")
	flight.last_gate = 3
	assert_str(flight.gate_text()).is_equal("4")
	flight.gate = 0
	assert_str(flight.gate_text()).is_equal("1")


func test_money_and_leads() -> void:
	assert_str(Amounts.money(-1234567)).is_equal("-$1,234,567")
	assert_str(Amounts.number(999)).is_equal("999")
	assert_int(Lead.at_least(9)).is_equal(12)
	assert_int(Lead.at_least(999)).is_equal(60)


func test_a_language_knows_which_texts_it_has() -> void:
	assert_bool(StringTable.has("WORRY_BAGS_WAIT")).is_true()
	assert_bool(StringTable.has("WORRY_BAGS_WAIT_NEVER")).is_false()
	assert_str(Counted.text("WORRY_BAGS_WAIT", 1)).is_equal(tr("WORRY_BAGS_WAIT_ONE"))
	assert_str(Counted.text("WORRY_BAGS_WAIT", 9)).is_equal(tr("WORRY_BAGS_WAIT"))
