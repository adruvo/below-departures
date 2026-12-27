extends GdUnitTestSuite

## The hand of the player, without a mouse: point, press, release.

var _airport: Airport
var _tool: BuildTool
var _refused: Array[String] = []
var _selected: Dictionary = {}


func before_test() -> void:
	_airport = Airport.open("puddleton", 3)
	_tool = BuildTool.new(_airport)
	_refused = []
	_selected = {}
	_tool.refused.connect(func(problem: String) -> void: _refused.append(problem))
	_tool.selected.connect(func(part: Dictionary) -> void: _selected = part)


func _drag(from: Vector2i, to: Vector2i) -> void:
	_tool.point_at(from)
	_tool.press()
	_tool.point_at(to)
	_tool.release()


func _kind_at(x: int, y: int) -> String:
	return _airport.sim.part_at(Vector2i(x, y)).get("kind", "")


func test_a_drag_lays_belts_round_a_corner() -> void:
	_tool.take_part("belt")
	_drag(Vector2i(3, 9), Vector2i(7, 9))
	assert_str(_kind_at(5, 9)).is_equal("belt")
	_drag(Vector2i(8, 8), Vector2i(11, 11))
	assert_str(_kind_at(11, 11)).is_equal("belt")
	assert_str(_kind_at(8, 11)).is_equal("")


func test_the_price_is_known_before_building() -> void:
	_tool.take_part("belt")
	_tool.point_at(Vector2i(3, 9))
	_tool.press()
	_tool.point_at(Vector2i(6, 9))
	assert_int(_tool.cost).is_equal(4 * PartCatalog.cost("belt"))
	assert_str(_kind_at(3, 9)).is_equal("")
	_tool.cancel()
	assert_bool(_tool.is_dragging).is_false()
	assert_str(_tool.kind).is_equal("belt")
	_tool.cancel()
	assert_str(_tool.kind).is_equal("")


func test_undo_and_redo() -> void:
	_tool.take_part("reader")
	_tool.point_at(Vector2i(4, 9))
	_tool.press()
	assert_str(_kind_at(4, 9)).is_equal("reader")
	_tool.undo()
	assert_str(_kind_at(4, 9)).is_equal("")
	_tool.redo()
	assert_str(_kind_at(4, 9)).is_equal("reader")


func test_turning_and_mirroring() -> void:
	_tool.take_part("diverter")
	_tool.point_at(Vector2i(4, 9))
	_tool.rotate()
	_tool.flip()
	_tool.press()
	var part: Dictionary = _airport.sim.part_at(Vector2i(4, 9))
	assert_str(str(part["dir"])).is_equal("south")
	assert_bool(Fields.flag(part, "mirror")).is_true()


func test_foreign_land_is_refused() -> void:
	_tool.take_part("belt")
	_tool.point_at(Vector2i(40, 20))
	assert_str(_tool.problem).is_equal("no_ground")
	_tool.press()
	_tool.release()
	assert_array(_refused).is_equal(["no_ground"])


func test_an_area_is_erased() -> void:
	_tool.take_part("belt")
	_drag(Vector2i(3, 9), Vector2i(7, 9))
	_tool.take_eraser()
	_drag(Vector2i(2, 8), Vector2i(5, 10))
	assert_str(_kind_at(5, 9)).is_equal("")
	assert_str(_kind_at(6, 9)).is_equal("belt")
	_tool.point_at(Vector2i(6, 9))
	_tool.erase_here()
	assert_str(_kind_at(6, 9)).is_equal("")


func test_a_copy_can_be_put_down_elsewhere() -> void:
	_tool.take_part("belt")
	_drag(Vector2i(3, 9), Vector2i(6, 9))
	_tool.take_copier()
	_drag(Vector2i(3, 9), Vector2i(6, 9))
	assert_int(_tool.mode).is_equal(BuildTool.Mode.PASTE)
	_tool.point_at(Vector2i(20, 10))
	_tool.press()
	var found: int = _airport.sim.parts_in(Rect2i(15, 10, 10, 1)).size()
	assert_int(found).is_equal(4)


func test_bounds_of_parts() -> void:
	var parts: Array = [{"cell": [4, 5]}, {"cell": [6, 9]}, {"cell": [3, 7]}]
	assert_object(CopiedParts.bounds_of(parts)).is_equal(Rect2i(3, 5, 4, 5))


func test_pointing_without_a_tool_selects_or_offers_land() -> void:
	var offered: Array[int] = []
	_tool.land_pressed.connect(func(parcel: int) -> void: offered.append(parcel))
	_tool.point_at(Vector2i(5, 5))
	_tool.press()
	assert_str(str(_selected["kind"])).is_equal("reader")
	_tool.point_at(Vector2i(35, 5))
	_tool.press()
	assert_dict(_selected).is_empty()
	assert_array(offered).is_equal([1])


func test_a_second_click_on_a_sign_means_the_field_below_it() -> void:
	_tool.point_at(Vector2i(5, 5))
	_tool.look_at_part(Vector2i(4, 5))
	assert_that(Fields.cell(_selected)).is_equal(Vector2i(4, 5))
	_tool.look_at_part(Vector2i(4, 5))
	assert_str(str(_selected["kind"])).is_equal("reader")
	_tool.look_at_part(Vector2i(4, 5))
	assert_that(Fields.cell(_selected)).is_equal(Vector2i(4, 5))


func test_configure_changes_a_rule() -> void:
	_tool.take_part("diverter")
	_tool.point_at(Vector2i(4, 9))
	_tool.press()
	var rule: Dictionary = {"by": "flight", "flights": [1]}
	(
		assert_str(_airport.order({"do": "configure", "cell": [4, 9], "config": {"rule": rule}}))
		. is_empty()
	)
	var there: Dictionary = RuleText.rule_of(_airport.sim.part_at(Vector2i(4, 9)))
	assert_str(str(there["by"])).is_equal("flight")


func test_another_press_on_the_same_part_is_nothing_to_undo() -> void:
	_tool.take_part("belt")
	_drag(Vector2i(8, 9), Vector2i(8, 9))
	_drag(Vector2i(8, 9), Vector2i(8, 9))
	assert_array(_refused).is_equal(["stands_there"])
	_tool.undo()
	assert_str(_kind_at(8, 9)).is_empty()


## "Not your land" was the answer to everything that did not fit.
func test_the_reason_names_what_is_wrong() -> void:
	Settings.set_language("en")
	var store: Dictionary = {"kind": "lost_found", "cell": Vector2i(30, 3), "dir": "east"}
	var said: String = RefusalText.of(_airport, "no_ground", [store], Vector2i.ZERO)
	assert_str(said).contains("$600")
	store["cell"] = Vector2i(0, 0)
	store["dir"] = "north"
	said = RefusalText.of(_airport, "no_ground", [store], Vector2i.ZERO)
	assert_str(said).not_contains("$").not_contains("{").not_contains("BUILD_")
	assert_int(RefusalText.bad_fields(_airport, [store]).size()).is_greater(0)
	store["cell"] = Vector2i(8, 9)
	assert_array(RefusalText.bad_fields(_airport, [store])).is_empty()


func test_land_says_what_it_opens() -> void:
	assert_int(Land.openings(_airport, 1).size()).is_equal(2)
	assert_int(Land.openings(_airport, 2).size()).is_greater(0)


func test_a_new_belt_goes_over_the_one_that_smokes() -> void:
	var saved: String = FileAccess.get_file_as_string(
		"res://test/fixtures/nights/smoking_belt.json"
	)
	var airport: Airport = Airport.open("puddleton", 1, saved)
	assert_str(airport.order({"do": "open_day"})).is_empty()
	while airport.is_day() and airport.sim.failing().is_empty():
		airport.run(Airport.TICKS_PER_SECOND)
	var smoking: Array = airport.sim.failing()
	assert_int(smoking.size()).is_greater(0)
	var fault: Dictionary = smoking[0]
	var cell: Vector2i = Fields.cell(fault)
	var part: Dictionary = airport.sim.part_at(cell)
	var tool: BuildTool = BuildTool.new(airport)
	tool.take_part(str(part["kind"]))
	tool.dir = ["east", "south", "west", "north"].find(str(part["dir"]))
	tool.point_at(cell)
	tool.press()
	tool.release()
	assert_int(airport.sim.failing().size()).is_equal(smoking.size() - 1)


## Every field the hand went over, down, along and up again, field by field and in jumps.
func test_a_belt_lies_where_it_was_drawn() -> void:
	var path: Array[Vector2i] = [Vector2i(3, 9)]
	for step: Vector2i in [
		Vector2i.DOWN, Vector2i.DOWN, Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.RIGHT, Vector2i.UP
	]:
		path.append(path[-1] + step)
	_tool.take_part("belt")
	_tool.point_at(path[0])
	_tool.press()
	for cell: Vector2i in path.slice(1):
		_tool.point_at(cell)
	assert_array(_tool.plan.map(Fields.cell)).is_equal(path)
	_tool.release()
	for cell: Vector2i in path:
		assert_str(_kind_at(cell.x, cell.y)).is_equal("belt")
	# It goes on from its end, whatever that touches, and makes no diverter there.
	assert_vector(_tool._belt.end).is_equal(path[-1])
	assert_str(str(_airport.sim.part_at(path[-1])["dir"])).is_equal("north")
	_drag(path[-1], path[-1] + Vector2i(3, 0))
	assert_str(_kind_at(path[-1].x, path[-1].y)).is_equal("belt")
	assert_bool(BeltHand.branches_off("belt", _tool.plan)).is_false()


## A machine looks to the belt that leads up to it, unless the player has turned it.
func test_a_machine_turns_to_the_belt_it_touches() -> void:
	_tool.take_part("belt")
	_drag(Vector2i(3, 9), Vector2i(6, 9))
	_tool.take_part("reader")
	_tool.dir = 1
	_tool.point_at(Vector2i(7, 9))
	assert_str(str(_tool.plan[0]["dir"])).is_equal("east")
	_tool.rotate()
	assert_str(str(_tool.plan[0]["dir"])).is_not_equal("east")
