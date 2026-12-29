extends GdUnitTestSuite

## What helps to plan before anything is lost: numbers on parts and plates, what the bags of a
## contract cannot stand, the question before the airport opens, and pages that always fit.

var _airport: Airport


func before() -> void:
	Settings.use_path(create_temp_dir("planning").path_join("settings.cfg"))


func before_test() -> void:
	Settings.set_language("en")
	_airport = Airport.open("puddleton", 5)


func after_test() -> void:
	Settings.set_language("en")


func test_parts_say_how_many_bags_a_minute_they_take() -> void:
	assert_str(RateText.of_kind(_airport, "belt")).is_equal("180 bags a minute")
	assert_str(RateText.of_kind(_airport, "")).is_empty()
	var belt: Dictionary = {"kind": "belt", "rate": 120, "today": 1}
	assert_array(Array(RateText.of_part(belt))).is_equal(
		["120 bags a minute", "One bag came by today"]
	)
	var loop: Dictionary = {"kind": "sorter_track", "held": 7, "room": 40}
	assert_str(RateText.of_part(loop)[0]).contains("7").contains("40")
	assert_str(RateText.of_load({"bags": 0, "peak": 9})).is_empty()
	assert_str(RateText.of_load({"bags": 20, "peak": 9, "flight": 0})).contains("9")
	var door: Dictionary = {"bags": 240, "peak": 9, "flight": 200, "plain": 130}
	assert_str(RateText.of_load(door)).contains("200").contains("130")


func test_a_store_says_how_much_it_holds_and_what_waits_for_it() -> void:
	assert_str(RateText.of_kind(_airport, "store")).contains("Holds")
	var words: PackedStringArray = RateText.of_tomorrow({"waits": 56, "room": 27, "peak": 40})
	assert_int(words.size()).is_equal(1)
	assert_str(words[0]).contains("56").contains("27")
	assert_str(RateText.of_tomorrow({"waits": 0, "room": 0, "peak": 40})[0]).contains("40")
	var empty: Dictionary = {"waits": 0, "room": 100, "peak": 40, "before": [3, 4]}
	assert_str(RateText.of_tomorrow(empty)[0]).contains("empty")


func test_words_follow_their_number() -> void:
	Settings.set_language("sk")
	assert_str(Counted.text("RATE_TODAY", 1)).contains("jeden kufor")
	assert_str(Counted.text("RATE_TODAY", 3)).contains("kufre")
	assert_str(Counted.text("RATE_TODAY", 5)).contains("kufrov")
	Settings.set_language("en")
	assert_str(Counted.text("CAUSE_ADVICE", 3)).is_equal(tr("CAUSE_ADVICE"))


func test_halls_say_their_name_and_what_they_send_tomorrow() -> void:
	var plates: HallPlateView = auto_free(HallPlateView.new())
	add_child(plates)
	plates.set_up(ViewStage.of(_airport))
	assert_int(plates.get_child_count()).is_equal(_airport.source_count())
	assert_str(plates.words_of(0)).is_not_empty()
	assert_str(_airport.order({"do": "open_day"})).is_empty()
	plates.refresh()
	assert_str(plates.words_of(0)).is_empty()


func test_a_contract_says_what_its_bags_cannot_stand() -> void:
	var said: Dictionary[String, bool] = {}
	for id: String in Catalog.airports():
		var airport: Airport = Airport.open(id, 1)
		for contract: Dictionary in Fields.list(airport.map, "contracts"):
			for line: String in ContractText.needs(
				airport, ContractText.flights_of(airport, contract)
			):
				assert_str(line).not_contains("NEED_").not_contains("{")
				said[line] = true
	assert_int(said.size()).is_greater(4)


func test_early_bags_need_advice_until_a_day_with_them_went_well() -> void:
	var early: Array = ContractText.flights_of(_airport, _airport.contract("early_birds"))
	var said: PackedStringArray = ContractText.needs(_airport, early)
	assert_int(said.size()).is_equal(1)
	# The airport sells a store one day, so the advice names it.
	assert_str(said[0]).ends_with(tr("NEED_EARLY").get_slice("{gate}", 1))
	assert_int(_needs("mail_run").size()).is_equal(0)
	# Everybody whose bags come before their gate says so, not only those who are called early.
	for id: String in ["school_trip", "brass_band"]:
		assert_int(_needs(id).size()).is_greater(0)
	while _says_store(early):
		assert_int(Fields.whole(_airport.sim.books(), "day")).is_less(12)
		BotPlayer.prepare(_airport)
		assert_str(_airport.order({"do": "open_day"})).is_empty()
		_airport.run(Airport.TICKS_PER_SECOND * 1000)


func _needs(id: String) -> PackedStringArray:
	return ContractText.needs(_airport, ContractText.flights_of(_airport, _airport.contract(id)))


func _says_store(flights: Array) -> bool:
	var advice: String = tr("NEED_EARLY").get_slice("{gate}", 1)
	return ContractText.needs(_airport, flights)[0].ends_with(advice)


func test_an_empty_till_says_what_could_be_sold() -> void:
	assert_dict(PartCatalog.dearest(_airport)).is_not_empty()
	BotPlayer.prepare(_airport)
	var best: Dictionary = PartCatalog.dearest(_airport)
	assert_str(tr("HELP_SELL").format(best)).not_contains("{")


func test_a_hall_without_a_way_is_asked_about_until_it_is_waved_through() -> void:
	var check: OpeningCheck = OpeningCheck.new()
	var worries: Array[Dictionary] = check.worries(_airport)
	assert_array(worries).is_not_empty()
	var dialog: ConfirmDialog = auto_free(check.dialog(_airport, worries))
	assert_object(dialog).is_not_null()
	check.wave_through(worries)
	assert_array(check.worries(_airport)).is_empty()
	BotPlayer.prepare(_airport)
	assert_array(check.worries(_airport)).is_empty()


## A new mistake stands before the known ones, the dearest first, each with its number of bags.
func test_what_is_new_and_dear_is_asked_about_first() -> void:
	var check: OpeningCheck = OpeningCheck.new()
	var known: Array[Dictionary] = [_fault("too_slow", 1, 90)]
	check.wave_through(known)
	var faults: Array[Dictionary] = [
		_fault("dead_end", 3, 176), _fault("too_slow", 1, 90), _fault("gate_cut", 5, 4)
	]
	var dialog: ConfirmDialog = auto_free(check.dialog(_airport, faults))
	var lines: PackedStringArray = dialog._message.split("\n")
	assert_str(lines[0]).contains("176")
	assert_str(lines[1]).contains("4 bags")
	assert_str(lines[2]).contains("90")
	assert_bool(check.is_news(faults[1])).is_false()


func _fault(cause: String, column: int, bags: int) -> Dictionary:
	return {
		"cause": cause,
		"place": [column, 7],
		"cell": [column, 7],
		"flights": [0],
		"halls": [0],
		"gate": 0,
		"bags": bags
	}


## Whoever has built a scanner with its second look once lays the next one in one go.
func test_a_scanner_is_laid_again_with_everything_around_it() -> void:
	var airport: Airport = Airport.open("alpine_halt", 4)
	BotPlayer.prepare(airport)
	var panel: BlueprintPanel = auto_free(BlueprintPanel.new())
	add_child(panel)
	panel.set_up(PlanBook.new(airport))
	panel.toggle()
	var taken: Array[Array] = []
	panel.taken.connect(func(parts: Array) -> void: taken.append(parts))
	var lines: Array[Node] = panel.find_children("*", "PlanPicture", true, false)
	assert_int(lines.size()).is_greater(0)
	var block: Button = lines[0].get_parent()
	block.pressed.emit()
	var kinds: Array = taken[0].map(func(part: Dictionary) -> String: return part["kind"])
	assert_array(kinds).contains(["scanner", "second_look"])


func test_what_is_too_large_is_drawn_smaller_and_what_fits_is_left_alone() -> void:
	var room: Control = auto_free(Control.new())
	room.size = Vector2(440.0, 240.0)
	add_child(room)
	var box: FitBox = FitBox.page(room)
	var content: Control = Control.new()
	content.custom_minimum_size = Vector2(800.0, 100.0)
	box.add_child(content)
	await await_idle_frame()
	await await_idle_frame()
	assert_float(content.scale.x).is_equal_approx(0.5, 0.001)
	assert_vector(content.position).is_equal_approx(Vector2(0.0, 75.0), Vector2.ONE * 0.1)
	content.custom_minimum_size = Vector2(200.0, 100.0)
	await await_idle_frame()
	await await_idle_frame()
	assert_float(content.scale.x).is_equal(1.0)
	assert_vector(content.position).is_equal_approx(Vector2(100.0, 50.0), Vector2.ONE * 0.1)


## Letters that are wider than their plate lost the first one.
func test_what_stands_on_a_plate_fits_on_it() -> void:
	Settings.set_language("sk")
	var plates: HallPlateView = auto_free(HallPlateView.new())
	add_child(plates)
	plates.set_up(ViewStage.of(_airport))
	for plate: HallPlateView.Plate in plates._plates:
		for label: Label3D in [plate.title, plate.words]:
			assert_float(label.get_aabb().size.x).is_less_equal(HallPlateView.SIZE.x)
	Settings.set_language("en")
