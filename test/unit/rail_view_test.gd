extends GdUnitTestSuite

## Rails that run together are one bundle, and the pointer finds each of them.


func _rail(from: Vector2, to: Vector2) -> RailView.Rail:
	var rail: RailView.Rail = RailView.Rail.new()
	rail.from = Vector3(from.x, 0.0, from.y)
	rail.to = Vector3(to.x, 0.0, to.y)
	return rail


func _leaders(rails: Array[RailView.Rail]) -> int:
	RailView.bundle(rails)
	return rails.filter(func(rail: RailView.Rail) -> bool: return rail.leads).size()


func test_the_longest_rail_stands_for_those_beside_it() -> void:
	var rails: Array[RailView.Rail] = [
		_rail(Vector2(2.0, 1.0), Vector2(18.0, 1.0)),
		_rail(Vector2(0.0, 0.0), Vector2(20.0, 0.0)),
		# The way back counts as well.
		_rail(Vector2(19.0, 2.0), Vector2(1.0, 2.0)),
	]
	assert_int(_leaders(rails)).is_equal(1)
	assert_float(rails[0].length()).is_equal(20.0)
	assert_bool(rails[0].leads).is_true()


func test_rails_that_cross_or_lie_apart_stand_for_themselves() -> void:
	var rails: Array[RailView.Rail] = [
		_rail(Vector2(0.0, 0.0), Vector2(20.0, 0.0)),
		_rail(Vector2(10.0, -9.0), Vector2(10.0, 9.0)),
		_rail(Vector2(0.0, 12.0), Vector2(18.0, 12.0)),
	]
	assert_int(_leaders(rails)).is_equal(3)


func test_the_pointer_finds_the_nearest_rail() -> void:
	var airport: Airport = Airport.open("dune_gate", 1)
	var tool: BuildTool = BuildTool.new(airport)
	var from: Vector2i = Vector2i(Land.owned(airport)[-1].get_center()) - Vector2i(6, 1)
	for row: int in 2:
		tool.take_part("cart_start")
		tool.point_at(from + Vector2i(0, row * 2))
		tool.press()
		tool.point_at(from + Vector2i(9, row * 2))
		tool.release()
		assert_str(tool.problem).is_empty()
	var rails: RailView = auto_free(RailView.new())
	rails.rebuild(airport.sim)
	assert_int(rails.leaders()).is_equal(1)
	var first: int = rails.rail_at(Floors.spot(from + Vector2i(4, 0)))
	var second: int = rails.rail_at(Floors.spot(from + Vector2i(4, 2)))
	assert_int(first).is_greater_equal(0)
	assert_int(second).is_greater_equal(0)
	assert_int(first).is_not_equal(second)
	assert_int(rails.rail_at(Floors.spot(from + Vector2i(4, 9)))).is_equal(-1)
	assert_int(rails.rail_at(Vector3.INF)).is_equal(-1)
