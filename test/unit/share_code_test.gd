extends GdUnitTestSuite

## Codes as players meet them: the dialog, the blueprints, and texts that are no codes at all. The
## format itself is fuzzed in native/sim/tests/world/share.rs.

var _airport: Airport


func before_test() -> void:
	Settings.use_path(create_temp_dir("codes").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	Save.use_path(create_temp_dir("codes").path_join("save.json"))
	Save.data = SaveMigrations.defaults()
	_airport = Airport.open("puddleton", 1)


func after() -> void:
	Settings.set_reduced_motion(false)


func _dialog(wanted: String) -> CodePage:
	var dialog: CodePage = auto_free(CodePage.create(wanted))
	add_child(dialog)
	return dialog


## Parts of the machine that stands at the first airport, after a trip through the save file.
func _saved_parts() -> Array:
	var content: Dictionary = ShareCode.read(ShareCode.of_airport(_airport), "airport")
	var parts: Array = JSON.parse_string(JSON.stringify(content["parts"]))
	return parts


func test_a_blueprint_survives_the_save_file_and_the_code() -> void:
	var parts: Array = _saved_parts()
	assert_array(parts).is_not_empty()
	var code: String = ShareCode.of_blueprint(_airport, parts)
	assert_str(code).starts_with(ShareCode.MARK)
	var content: Dictionary = ShareCode.read(code, "blueprint")
	assert_int(Fields.list(content, "parts").size()).is_equal(parts.size())
	assert_int(_airport.sim.parts_for_here(code).size()).is_equal(parts.size())
	# Elsewhere the parts stay, only rules about flights nobody knows there go.
	var elsewhere: Airport = Airport.open("meridian", 1)
	assert_int(elsewhere.sim.parts_for_here(code).size()).is_equal(parts.size())


func test_other_texts_say_what_is_wrong() -> void:
	var good: String = ShareCode.of_airport(_airport)
	var cases: Dictionary[String, String] = {
		"": "no_code",
		"see you at the gate": "no_code",
		good.left(good.length() - 9): "damaged",
		"BELOW99-abcd": "too_new",
		"x".repeat(ShareCode.LONGEST + 1): "no_code",
	}
	for text: String in cases:
		assert_dict(ShareCode.read(text, "airport")).is_equal({"problem": cases[text]})
	assert_dict(ShareCode.read(good, "blueprint")).is_equal({"problem": "other_kind"})


func test_every_problem_has_words() -> void:
	for problem: String in ["no_code", "damaged", "too_new", "impossible", "other_kind"]:
		var key: String = "CODE_PROBLEM_" + problem.to_upper()
		assert_str(tr(key)).is_not_equal(key)


func test_the_dialog_takes_a_good_code_only() -> void:
	var dialog: CodePage = _dialog("airport")
	var taken: Array = []
	dialog.accepted.connect(func(code: String, _holds: Dictionary) -> void: taken.append(code))
	dialog.read("hello")
	assert_bool(dialog._use.disabled).is_true()
	var good: String = ShareCode.of_airport(_airport)
	dialog.read("  " + good + "\n")
	assert_bool(dialog._use.disabled).is_false()
	assert_str(dialog._says.text).contains(tr("AIRPORT_PUDDLETON"))
	dialog._use.pressed.emit()
	assert_array(taken).is_equal([good])


func test_a_plan_from_a_code_waits_among_the_blueprints() -> void:
	var panel: BlueprintPanel = auto_free(BlueprintPanel.new())
	add_child(panel)
	panel.set_up(PlanBook.new(_airport))
	var code: String = ShareCode.of_blueprint(_airport, _saved_parts())
	panel._on_code(code, ShareCode.read(code, "blueprint"))
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	assert_int(saved.size()).is_equal(1)
	assert_str(saved[0]["code"]).is_equal(code)
	var taken: Array = []
	panel.taken.connect(func(parts: Array) -> void: taken.assign(parts))
	panel._take(code)
	assert_int(taken.size()).is_equal(_saved_parts().size())
