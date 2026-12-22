extends GdUnitTestSuite

const SEED: int = 5

var _events: Array[String] = []
var _machine_changes: int = 0


func before_test() -> void:
	_events = []
	_machine_changes = 0


func _airport(id: String = "puddleton") -> Airport:
	var airport: Airport = Airport.open(id, SEED)
	airport.happened.connect(func(event: Dictionary) -> void: _events.append(str(event["type"])))
	airport.machine_changed.connect(func() -> void: _machine_changes += 1)
	return airport


func test_a_day_runs_from_opening_to_report() -> void:
	var airport: Airport = _airport()
	assert_bool(airport.is_day()).is_false()
	airport.sim.let_bot_prepare()
	assert_str(airport.order({"do": "open_day"})).is_equal("")
	assert_str(airport.clock_text(airport.now())).is_equal("05:30")
	while airport.is_day():
		airport.run(200)
	assert_array(_events).contains(["day_started", "plane_arrived", "delivered", "day_ended"])
	var report: Dictionary = Fields.group(airport.sim.books(), "report")
	assert_int(Fields.whole(report, "delivered")).is_greater(0)


func test_only_changes_of_the_machine_redraw_it() -> void:
	var airport: Airport = _airport()
	var belt: Dictionary = {"kind": "belt", "cell": [3, 9], "dir": "east"}
	assert_str(airport.order({"do": "edit", "place": [belt]})).is_equal("")
	assert_int(_machine_changes).is_equal(1)
	airport.order({"do": "undo"})
	assert_int(_machine_changes).is_equal(2)
	airport.order({"do": "open_day"})
	assert_int(_machine_changes).is_equal(2)


func test_a_refused_order_says_why() -> void:
	var airport: Airport = _airport()
	var belt: Dictionary = {"kind": "belt", "cell": [40, 20], "dir": "east"}
	assert_str(airport.order({"do": "edit", "place": [belt]})).is_equal("no_ground")
	assert_int(_machine_changes).is_equal(0)


func test_a_save_goes_on_where_it_stopped() -> void:
	var airport: Airport = _airport()
	airport.order({"do": "open_day"})
	airport.run(700)
	var copy: Airport = Airport.open("puddleton", 1, airport.sim.save_text())
	assert_float(copy.now()).is_equal(airport.now())
	airport.run(900)
	copy.run(900)
	assert_str(copy.sim.save_text()).is_equal(airport.sim.save_text())


func test_a_save_of_another_version_is_refused() -> void:
	assert_object(Airport.open("puddleton", 1, "{}")).is_null()


func test_places_and_names() -> void:
	var airport: Airport = _airport()
	assert_int(airport.parcel_for_sale(Vector2i(30, 3))).is_equal(1)
	assert_int(airport.parcel_for_sale(Vector2i(3, 3))).is_equal(-1)
	assert_int(airport.flight_index("GG")).is_equal(1)
	assert_int(airport.flight_index("nope")).is_equal(-1)
	assert_int(airport.stand_count()).is_equal(5)
	assert_int(airport.source_count()).is_equal(2)
	assert_vector(airport.source_cell(0)).is_equal(Vector2i(0, 5))
	assert_vector(airport.chute_cell(1)).is_equal(Vector2i(16, 0))
	assert_str(str(airport.contract("mail_run")["airline"])).is_equal("parcel_pigeon")
	assert_dict(airport.contract("nope")).is_empty()


func test_the_showcase_of_the_menu_still_runs() -> void:
	var shown: Airport = Airport.open("puddleton", 0, ContentFiles.text("showcase.json"))
	assert_object(shown).is_not_null()
	assert_bool(shown.is_day()).is_true()
	assert_int(shown.sim.bag_count()).is_greater(40)
