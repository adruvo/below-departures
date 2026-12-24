extends GdUnitTestSuite


func test_defaults_are_current_version() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_bool(SaveMigrations.can_migrate(data)).is_true()


func test_version_of_handles_json_numbers_and_garbage() -> void:
	assert_int(SaveMigrations.version_of({"version": 2.0})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2.5})).is_equal(0)
	assert_int(SaveMigrations.version_of({"version": "3"})).is_equal(0)
	assert_int(SaveMigrations.version_of({})).is_equal(0)


func test_current_version_is_kept_and_missing_keys_filled() -> void:
	var source: Dictionary = {"version": 1, "current": "puddleton", "extra": "kept"}
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_str(SaveProfile.current(data)).is_equal("puddleton")
	assert_str(str(data["extra"])).is_equal("kept")
	assert_bool(data.has("blueprints")).is_true()
	assert_bool(source.has("blueprints")).is_false()


func test_unknown_versions_are_rejected() -> void:
	assert_dict(SaveMigrations.migrate({"version": 99})).is_empty()
	assert_dict(SaveMigrations.migrate({"version": 0})).is_empty()
	assert_dict(SaveMigrations.migrate({"current": "puddleton"})).is_empty()
	assert_bool(SaveMigrations.can_migrate({"version": 99})).is_false()


## The number in the rule was the place of the flight in the airport file of that time.
func test_blueprints_become_codes_that_know_their_flights() -> void:
	var rule: Dictionary = {"by": "flight", "flights": [1.0], "except": false}
	var part: Dictionary = {
		"kind": "diverter",
		"cell": [8.0, 5.0],
		"dir": "east",
		"mirror": true,
		"config": {"rule": rule}
	}
	var blueprints: Array = [
		{"airport": "puddleton", "parts": [part]}, {"parts": [part]}, {"parts": []}, "broken"
	]
	var data: Dictionary = SaveMigrations.migrate(
		{"version": 3, "current": "alpine_halt", "blueprints": blueprints}
	)
	var names: Array = SaveProfile.blueprints(data).map(
		func(blueprint: Dictionary) -> Array:
			var code: Dictionary = ShareCode.read(str(blueprint["code"]), "blueprint")
			return Fields.list(Fields.group(code, "names"), "flights")
	)
	assert_array(names[0]).is_equal(["GG"])
	assert_int(names.size()).is_equal(2)
	assert_array(names[1]).is_not_equal(["GG"])


func test_the_airports_of_all_careers_move_out_of_an_older_profile() -> void:
	var data: Dictionary = (
		SaveMigrations
		. migrate(
			{
				"version": 2,
				"slot": 1,
				"airports": {"puddleton": {"world": "second", "day": 4}, "alpine_halt": {"day": 1}},
				"shelf": [{"airports": {"puddleton": {"world": "first", "day": 9}}}, {}, "broken"],
				"daily": {"date": 20800, "world": "today"},
			}
		)
	)
	assert_dict(data["worlds"]).is_equal(
		{"0_puddleton": "first", "1_puddleton": "second", "daily": "today"}
	)
	assert_int(SaveProfile.day(data, "puddleton")).is_equal(4)
	assert_int(SaveProfile.day(SaveProfile.career_in(data, 0), "puddleton")).is_equal(9)
	assert_bool(SaveProfile.has_begun_daily(data, 20800)).is_true()
	assert_str(JSON.stringify(data["airports"])).not_contains("second")
