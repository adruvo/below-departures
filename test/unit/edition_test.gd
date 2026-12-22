extends GdUnitTestSuite

## The demo ends after the first day of its second airport, and the full game goes on from there.

const LAST: String = "alpine_halt"


func before_test() -> void:
	Save.use_path(create_temp_dir("edition").path_join("save.json"))
	Edition.is_demo_forced = true


func after_test() -> void:
	Edition.is_demo_forced = false


func _played(id: String) -> Airport:
	var airport: Airport = Airport.open(id, 1)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(400)
	return airport


func test_the_demo_has_two_airports() -> void:
	assert_array(Array(Edition.airports())).is_equal(["puddleton", LAST])
	SaveProfile.store_world(Save.data, LAST, "", 20, true, [0, 0, 0])
	assert_bool(SaveProfile.is_open(Save.data, "costa_mirage")).is_false()
	Edition.is_demo_forced = false
	assert_bool(SaveProfile.is_open(Save.data, "costa_mirage")).is_true()
	assert_int(Edition.airports().size()).is_equal(GameConfig.AIRPORTS.size())


func test_only_the_first_day_of_the_last_airport_can_be_played() -> void:
	assert_bool(Edition.is_over(Airport.open(LAST, 1))).is_false()
	assert_bool(Edition.is_over(_played("puddleton"))).is_false()
	var last: Airport = _played(LAST)
	assert_bool(Edition.is_over(last)).is_true()
	Edition.is_demo_forced = false
	assert_bool(Edition.is_over(last)).is_false()


func test_the_full_game_goes_on_where_the_demo_ended() -> void:
	var last: Airport = _played(LAST)
	Career.keep(last)
	Save.save_game()
	Edition.is_demo_forced = false
	Save.use_path(Save.store.path)
	var opened: Airport = Career.open_current()
	assert_str(opened.id).is_equal(LAST)
	assert_str(opened.sim.save_text()).is_equal(last.sim.save_text())


func test_a_save_of_the_full_game_opens_in_the_demo() -> void:
	SaveProfile.store_world(Save.data, "fogmoor", "text", 4, false, [0, 0, 0])
	assert_str(Career.open_current().id).is_equal("puddleton")
	assert_str(SaveProfile.world(Save.data, "fogmoor")).is_equal("text")
