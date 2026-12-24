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
	return Vector2i(Land.owned(_airport)[-1].get_center()) + Vector2i.UP


func _put(kind: String, from: Vector2i, to: Vector2i) -> void:
	_tool.take_part(kind)
	_tool.point_at(from)
	_tool.press()
	_tool.point_at(to)
	_tool.release()
	assert_str(_tool.problem).is_empty()


## How many of a model stand there since the last change.
func _count(model: String) -> int:
	var mesh: Mesh = ModelLibrary.mesh(ModelLibrary.MACHINES, model)
	var count: int = 0
	for node: MultiMeshInstance3D in _view.find_children("*", "MultiMeshInstance3D", true, false):
		if node.multimesh.mesh == mesh and not node.is_queued_for_deletion():
			count += node.multimesh.instance_count
	return count


func test_one_drag_builds_both_stations_of_a_cart_and_its_rail() -> void:
	var from: Vector2i = _spot() - Vector2i(6, 0)
	_put("cart_start", from, from + Vector2i(9, 0))
	assert_str(str(_airport.sim.part_at(from)["kind"])).is_equal("cart_start")
	assert_str(str(_airport.sim.part_at(from + Vector2i(9, 0))["kind"])).is_equal("cart_end")
	_view.rebuild(_airport.sim)
	assert_int(_view.find_children("*", "MultiMeshInstance3D", true, false).size()).is_equal(3)
	assert_int(PartCatalog.cost("cart_start")).is_greater(0)
	assert_str(PartCatalog.sold_as("cart_end")).is_equal("cart_start")


func test_rails_side_by_side_share_their_bows() -> void:
	var from: Vector2i = _spot() - Vector2i(6, 0)
	var bows: Array[int] = []
	for row: int in 2:
		var start: Vector2i = from + Vector2i(0, row)
		_put("cart_start", start, start + Vector2i(9, 0))
		_view.rebuild(_airport.sim)
		bows.append(_count("cart_post"))
	assert_int(bows[0]).is_greater_equal(2)
	assert_int(bows[1]).is_equal(bows[0])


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
	var numbers: Array = Land.low(_airport)[0]
	var low: Rect2 = Fields.area(numbers)
	var ducts: DuctView = DuctView.new()
	add_child(ducts)
	auto_free(ducts)
	ducts.set_up(ViewStage.of(_airport))
	assert_int(ducts.get_child_count()).is_greater(1)
	_tool.take_part("tower")
	_tool.point_at(Vector2i(low.position) + Vector2i(0, -1) + Vector2i(2, 2))
	assert_str(_tool.problem).is_not_empty()
