extends GdUnitTestSuite

## The last evening ends, whatever becomes of the last bag.

const STEP: float = 0.25
const LONGEST: float = 300.0

var _scenes: Array[FinaleScript.Scene] = []
var _lines: PackedStringArray = []


func _play(farewell_at: Callable, end_known: String = "", flags: Array = []) -> FinaleScript:
	_scenes.clear()
	_lines.clear()
	var script: FinaleScript = FinaleScript.new(FinaleGuests.of(flags))
	script.scene_changed.connect(func(scene: FinaleScript.Scene) -> void: _scenes.append(scene))
	script.line_changed.connect(func(line: String) -> void: _lines.append(line))
	var passed: float = 0.0
	while script.scene != FinaleScript.Scene.OVER and passed < LONGEST:
		var farewell: Dictionary = farewell_at.call(passed)
		script.advance(farewell, end_known if farewell.is_empty() else "", STEP)
		passed += STEP
	return script


static func _bag(end: Variant = null) -> Dictionary:
	return {"flight": 0, "is_last": true, "at": null, "end": end}


func test_a_bag_that_comes_home_ends_the_evening() -> void:
	var script: FinaleScript = _play(
		func(at: float) -> Dictionary: return _bag("home" if at > 30.0 else null)
	)
	assert_int(script.scene).is_equal(FinaleScript.Scene.OVER)
	assert_array(_scenes).is_equal(
		[
			FinaleScript.Scene.LIGHTS,
			FinaleScript.Scene.GLASS,
			FinaleScript.Scene.RIDE,
			FinaleScript.Scene.END,
			FinaleScript.Scene.QUILL,
			FinaleScript.Scene.OVER
		]
	)
	assert_array(_lines).contains(["ENDING_HOME", "ENDING_QUILL"])


## The day is over and the simulation says nothing more about the bag.
func test_a_bag_that_is_stuck_has_an_end_as_well() -> void:
	var script: FinaleScript = _play(
		func(at: float) -> Dictionary: return _bag() if at < 120.0 else {}, "missed"
	)
	assert_int(script.scene).is_equal(FinaleScript.Scene.OVER)
	assert_array(_lines).contains(["ENDING_WAIT", "ENDING_MISSED"])


## Whoever closed the game after the end sees the glass before the word.
func test_an_end_that_is_known_from_the_start_waits_for_the_glass() -> void:
	_play(func(_at: float) -> Dictionary: return _bag("kept"))
	assert_array(_scenes.slice(0, 4)).is_equal(
		[
			FinaleScript.Scene.LIGHTS,
			FinaleScript.Scene.GLASS,
			FinaleScript.Scene.RIDE,
			FinaleScript.Scene.END
		]
	)


## A line only comes when the bag is there or nobody can wait any longer, and there is silence after
## each of them.
func test_everybody_speaks_when_the_bag_comes_by() -> void:
	_scenes.clear()
	_lines.clear()
	var script: FinaleScript = FinaleScript.new(FinaleGuests.of([]))
	script.line_changed.connect(func(line: String) -> void: _lines.append(line))
	var said_at: PackedFloat32Array = []
	var passed: float = 0.0
	while passed < LONGEST and said_at.size() < 8:
		script.passed = int(maxf(passed - 20.0, 0.0) / 7.0)
		var before: int = _lines.size()
		script.advance(_bag(), "", STEP)
		passed += STEP
		if _lines.size() > before and _lines[-1].begins_with("FINALE_"):
			said_at.append(passed)
			assert_str(_lines[-2]).is_equal("")
	assert_int(said_at.size()).is_equal(8)
	for index: int in range(1, 8):
		assert_float(said_at[index] - said_at[index - 1]).is_between(6.0, 10.0)


func test_whoever_skips_only_hears_the_end() -> void:
	_lines.clear()
	var script: FinaleScript = FinaleScript.new(FinaleGuests.of([]))
	script.line_changed.connect(func(line: String) -> void: _lines.append(line))
	script.advance(_bag(), "", STEP)
	script.skip()
	for step: int in 8:
		script.advance(_bag("home" if step > 4 else null), "", STEP)
	assert_int(script.scene).is_equal(FinaleScript.Scene.END)
	assert_array(_lines).not_contains(["ENDING_TROLLEY"])


func test_nothing_happens_while_other_planes_wait() -> void:
	var script: FinaleScript = FinaleScript.new(FinaleGuests.of([]))
	for farewell: Dictionary in [{}, {"flight": 0, "is_last": false, "at": null, "end": null}]:
		script.advance(farewell, "home", 10.0)
	assert_int(script.scene).is_equal(FinaleScript.Scene.NONE)


func test_somebody_comes_from_every_airport_and_knows_what_was_done() -> void:
	var guests: Array[FinaleGuests.Guest] = FinaleGuests.of([])
	(
		assert_array(guests.map(func(guest: FinaleGuests.Guest) -> String: return guest.airport))
		. is_equal(Array(Catalog.airports()))
	)
	for guest: FinaleGuests.Guest in guests:
		assert_bool(guest.is_pleased).is_false()
		for model: String in guest.people + guest.animals + PackedStringArray([guest.model]):
			(
				assert_object(ModelLibrary.building(model))
				. override_failure_message(model)
				. is_not_null()
			)
	assert_str(FinaleGuests.of(["violin_home"])[3].says()).is_equal("FINALE_OLD_HARBOUR_KEPT")


## Every flag is one that a contract or a story of that airport leaves behind.
func test_what_the_guests_remember_can_happen() -> void:
	var stories: String = ContentFiles.text("stories.json")
	for entry: Dictionary in Fields.list(ContentFiles.parsed(FinaleGuests.FILE), "guests"):
		var flag: String = entry["kept"]
		var place: String = ContentFiles.text("evenings/%s.json" % entry["airport"])
		var contract: String = flag.trim_prefix("pleased_")
		var is_wish: bool = flag != contract and place.contains('"%s"' % contract)
		(
			assert_bool(is_wish or stories.contains('"flag": "%s"' % flag))
			. override_failure_message(flag)
			. is_true()
		)
