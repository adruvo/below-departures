extends GdUnitTestSuite

## What only Aurora North has: a bar that looks at the fuse, a corner for goodbyes, and ground on
## which nothing may move while somebody listens.

const AIRPORT: String = "aurora_north"


func after_test() -> void:
	Settings.set_language("en")


func test_a_bar_that_watches_the_fuse_says_when_it_opens() -> void:
	var airport: Airport = Airport.open(AIRPORT, 1)
	var hold: HoldNow = HoldNow.new()
	hold.by = HoldNow.FUSE
	hold.number = HoldNow.WARMTHS[1]
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		assert_str(hold.short(airport)).contains("40")
		assert_str(hold.sentence(airport)).contains("40").not_contains("{")


func test_a_goodbye_is_for_one_flight() -> void:
	var piece: PieceNow = PieceNow.new()
	piece.id = PieceNow.GOODBYE
	assert_bool(piece.asks_for_flight()).is_true()


func test_marked_ground_is_framed_with_the_name_of_the_wish() -> void:
	var airport: Airport = Airport.open(AIRPORT, 1)
	var view: WishFloorView = auto_free(WishFloorView.new())
	add_child(view)
	view.set_up(ViewStage.of(airport))
	assert_dict(WishFloorView.places_of(airport)).is_empty()
	# The first contract of the night wants silence on a piece of the floor.
	var signed: String = airport.sim.evening()["letters"][0]["contract"]
	var hush: Dictionary = {"kind": "hush", "area": [30, 1, 14, 10], "from": 290, "to": 310}
	airport.contract(signed)["wish"] = hush
	assert_str(String(airport.sign_contract(signed))).is_empty()
	view.refresh_books()
	var places: Dictionary[Rect2i, String] = WishFloorView.places_of(airport)
	assert_dict(places).contains_key_value(Rect2i(30, 1, 14, 10), tr("WISH_HUSH"))
	assert_str(WishText.rule(airport, signed, hush)).not_contains("{")


## The report names the bar as soon as it has learnt to look at the fuse, and not a day sooner.
func test_after_a_dark_evening_the_report_names_the_bar() -> void:
	var why: Dictionary = {
		"cause": "fuse_blown", "place": Vector2i(7, 25), "flights": [], "halls": []
	}
	var airport: Airport = Airport.open(AIRPORT, 1)
	assert_str(CauseText.repair(airport, why)).is_not_equal(tr("REPAIR_FUSE_BLOWN_WATCH"))
	while not Fields.list(airport.sim.books(), "settings").has("watch_fuse"):
		assert_int(Fields.whole(airport.sim.books(), "day")).is_less(5)
		BotPlayer.prepare(airport)
		assert_str(airport.order({"do": "open_day"})).is_empty()
		while airport.is_day():
			airport.run(400)
	assert_str(CauseText.repair(airport, why)).is_equal(tr("REPAIR_FUSE_BLOWN_WATCH"))
	assert_str(CauseText.helper(airport, why)).is_equal("hold_bar")
