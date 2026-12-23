extends GdUnitTestSuite

## Towers and carts of the second half: placed with the tool of the player, seen in the picture.

var _airport: Airport
var _tool: BuildTool
var _view: KeeperView


func before_test() -> void:
	_airport = Airport.open("dune_gate", 1)
	_tool = BuildTool.new(_airport)
	_view = KeeperView.new()
	add_child(_view)
	auto_free(_view)
	_view.set_up(1)


## Middle of the piece of land in the west, where no road runs.
func _spot() -> Vector2i:
	return Vector2i(_airport.own_land()[-1].get_center()) + Vector2i.UP


func _put(kind: String, from: Vector2i, to: Vector2i) -> void:
	_tool.take_part(kind)
	_tool.point_at(from)
	_tool.press()
	_tool.point_at(to)
	_tool.release()
	assert_str(_tool.problem).is_empty()


func test_one_drag_builds_both_stations_of_a_cart_and_its_rail() -> void:
	var from: Vector2i = _spot() - Vector2i(6, 0)
	_put("cart_start", from, from + Vector2i(9, 0))
	assert_str(str(_airport.sim.part_at(from)["kind"])).is_equal("cart_start")
	assert_str(str(_airport.sim.part_at(from + Vector2i(9, 0))["kind"])).is_equal("cart_end")
	_view.rebuild(_airport.sim)
	assert_int(_view.find_children("*", "MultiMeshInstance3D", true, false).size()).is_equal(3)
	assert_int(PartCatalog.cost("cart_start")).is_greater(0)
	assert_str(PartCatalog.sold_as("cart_end")).is_equal("cart_start")


func test_a_cart_wants_a_way() -> void:
	_tool.take_part("cart_start")
	_tool.point_at(_spot())
	assert_str(_tool.problem).is_empty()
	_tool.press()
	_tool.point_at(_spot() + Vector2i(1, 0))
	assert_str(_tool.problem).is_equal("no_partner")


func test_a_tower_has_a_crane_and_counts_its_bags() -> void:
	_tool.take_part("tower")
	_tool.point_at(_spot())
	_tool.press()
	_view.rebuild(_airport.sim)
	_view.refresh(_airport.sim)
	var boards: Array[Node] = _view.find_children("*", "Label3D", true, false)
	assert_int(boards.size()).is_equal(1)
	assert_str((boards[0] as Label3D).text).is_equal("0")


func test_nothing_tall_stands_under_the_ducts() -> void:
	var numbers: Array = _airport.low_ground()[0]
	var low: Rect2 = Fields.area(numbers)
	var ducts: DuctView = DuctView.new()
	add_child(ducts)
	auto_free(ducts)
	ducts.set_up(_airport.low_ground())
	assert_int(ducts.get_child_count()).is_greater(1)
	_tool.take_part("tower")
	_tool.point_at(Vector2i(low.position) + Vector2i(0, -1) + Vector2i(2, 2))
	assert_str(_tool.problem).is_not_empty()
