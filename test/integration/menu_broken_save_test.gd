# gdlint: disable=unused-argument
extends GdUnitTestSuite

## The main menu opens over every save: one from before the end of the first day, and one that
## somebody has damaged or edited by hand. No script error, and there is a way on.

const MENU: String = "res://src/game/menu/main_menu.tscn"
const ODD: Array[Variant] = ["x", 7, -1.5, [], [null, 3, "x"], {}, {"x": 1}, null]


func before_test() -> void:
	PlayerHand.prepare(create_temp_dir("menu_broken"))
	Career.keep(Airport.open("old_harbour", 1))


func after_test() -> void:
	PlayerHand.put_back()


func _open_menu(what: String) -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var way_on: Node = runner.scene().find_child("Continue", true, false)
	assert_object(way_on).override_failure_message("no way on with " + what).is_not_null()


func test_a_save_from_the_first_day() -> void:
	await _open_menu("a fresh airport")


@warning_ignore("unused_parameter")
func test_a_profile_with_something_odd_in_it(
	key: String,
	test_parameters := [
		["airports"],
		["current"],
		["blueprints"],
		["hints"],
		["slot"],
		["shelf"],
		["memory"],
		["day"],
		["finished"],
		["medals"],
		["star"],
		["carried"],
	]
) -> void:
	var good: Dictionary = Save.data.duplicate(true)
	for odd: Variant in ODD:
		var data: Dictionary = good.duplicate(true)
		if key in ["day", "finished", "medals", "star", "carried"]:
			data["airports"]["old_harbour"][key] = odd
		else:
			data[key] = odd
		Save.data = SaveMigrations.migrate(data)
		await _open_menu("%s: %s" % [key, odd])


func test_an_airport_with_odd_books() -> void:
	var airport: Airport = PlayerHand.night_of("old_harbour", 2)
	Career.keep(airport)
	await _open_menu("a day behind it")
