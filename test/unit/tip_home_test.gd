extends GdUnitTestSuite

## Tips belong to the airport that first needs them.


func test_no_tip_of_an_earlier_airport_comes_again() -> void:
	assert_bool(TipHome.is_open("security", "alpine_halt")).is_true()
	assert_bool(TipHome.is_open("security", "meridian")).is_false()
	assert_bool(TipHome.is_open("bag_skis", "meridian")).is_false()
	assert_bool(TipHome.is_open("first_fogmoor", "fogmoor")).is_true()
	assert_bool(TipHome.is_open("first_fogmoor", "dune_gate")).is_false()


func test_at_meridian_only_its_own_words_are_said() -> void:
	for home: String in Catalog.airports().slice(0, -1):
		for tip: String in Catalog.tips(home):
			assert_bool(TipHome.is_open(tip, "meridian")).override_failure_message(tip).is_false()
	assert_bool(TipHome.is_open("first_meridian", "meridian")).is_true()


func test_every_tip_has_words_and_an_airport_where_it_can_come_up() -> void:
	for id: String in Catalog.airports():
		var airport_file: Dictionary = ContentFiles.parsed("airports/%s.json" % id)
		for tip: String in Catalog.tips(id):
			assert_bool(TipHome.is_open(tip, id)).override_failure_message(tip).is_true()
			var key: String = "TIP_" + tip.to_upper()
			assert_str(tr(key)).override_failure_message(key).is_not_equal(key)
			if tip.begins_with("trouble_"):
				var troubles: Dictionary = airport_file["troubles"]
				assert_array(troubles["kinds"]).contains([tip.trim_prefix("trouble_")])
