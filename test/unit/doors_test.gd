extends GdUnitTestSuite

## Ways out have names: gates are numbered, carousels where a family waits have letters. A plane
## that comes home needs no gate of its own, it stands where nobody else wants to stand.

const NAMED: PackedStringArray = [
	"GATE_NUMBER",
	"GATE_PLAN_CLASH",
	"CAUSE_GATE",
	"CAUSE_TO_GATE",
	"CAUSE_AT_GATE",
	"LAND_GATE",
	"OUTLOOK_DOOR",
	"BOARD_LINE_TIP",
	"BOARD_ROW_TIP",
	"GATE_BLOCK_TIP",
	"CAPTION_GATE_OPENS",
	"CAPTION_GATE_CLOSES",
	"FLIGHT_FROM",
	"FLIGHT_OPEN",
	"FLIGHT_CLOSING",
	"FLIGHT_CLOSED",
	"FLIGHT_GONE",
]


func test_a_gate_has_a_number_and_a_carousel_a_letter() -> void:
	var hub: Airport = Airport.open("dune_gate", 3)
	assert_int(Doors.gates(hub)).is_equal(9)
	assert_str(Doors.short(hub, 6)).is_equal("7")
	assert_str(Doors.short(hub, 9)).is_equal("A")
	assert_str(Doors.short(hub, 10)).is_equal("B")
	assert_str(Doors.title(hub, 9)).is_not_equal(Doors.title(hub, 0))


func test_an_airport_without_carousels_has_only_gates() -> void:
	var small: Airport = Airport.open("puddleton", 3)
	assert_int(Doors.gates(small)).is_equal(small.stand_count())
	assert_bool(Doors.is_family(small, 0)).is_false()


func test_every_text_about_a_carousel_exists_in_both_languages() -> void:
	var hub: Airport = Airport.open("dune_gate", 3)
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		for key: String in NAMED:
			assert_str(TranslationServer.translate(key)).is_not_equal(key)
			assert_str(Doors.words(hub, key, 9)).is_not_equal(key + "_HOME")
	Settings.set_language("en")


func test_a_plane_that_comes_home_stands_at_a_free_gate() -> void:
	var hub: Airport = Airport.open("dune_gate", 3)
	var hatch: int = Fields.whole(hub.flight_defs[hub.flight_index("TE")], "source")
	var home: Dictionary = _flight(9, 3000, 4800, hatch)
	var alone: int = Parking.of(hub, [home])[0]
	assert_bool(Doors.is_family(hub, alone)).is_false()
	# Somebody boards there at the same time, so it goes next door.
	var beside: int = Parking.of(hub, [home, _flight(alone, 3500, 4500)])[0]
	assert_int(beside).is_not_equal(alone)
	assert_int(beside).is_not_equal(Parking.NOWHERE)
	# And back to the first one as soon as that plane is long gone.
	assert_int(Parking.of(hub, [home, _flight(alone, 500, 1000)])[0]).is_equal(alone)


func test_two_planes_that_come_home_do_not_share_a_gate() -> void:
	var hub: Airport = Airport.open("dune_gate", 3)
	var hatch: int = Fields.whole(hub.flight_defs[hub.flight_index("TE")], "source")
	var gates: PackedInt32Array = Parking.of(
		hub, [_flight(9, 3000, 4800, hatch), _flight(10, 3100, 4900, hatch), _flight(4, 1, 2)]
	)
	assert_int(gates[0]).is_not_equal(gates[1])
	assert_int(gates[2]).is_equal(4)


func _flight(stand: int, open: int, close: int, hall: int = 0) -> Dictionary:
	return {"stand": stand, "open": open, "close": close, "phase": "expected", "hall": hall}
