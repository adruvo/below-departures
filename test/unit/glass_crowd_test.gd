extends GdUnitTestSuite

## Who stands where on the last evening, see GlassCrowd.

const HALL: Vector2 = Vector2(60.0, 60.0)


## Up, to the side and up again, and back over its own way at the end.
static func _way() -> PackedVector2Array:
	var way: PackedVector2Array = []
	for step: int in 20:
		way.append(Vector2(30.0, 50.0 - step))
	for step: int in 14:
		way.append(Vector2(31.0 + step, 31.0))
	for step: int in 24:
		way.append(Vector2(44.0, 30.0 - step))
	return way


func _crowd(flags: Array) -> GlassCrowd:
	var way: PackedVector2Array = _way()
	var times: PackedFloat32Array = []
	for index: int in way.size():
		times.append(float(index) / way.size())
	var crowd: GlassCrowd = auto_free(GlassCrowd.new())
	add_child(crowd)
	crowd.set_up(way, times, HALL, FinaleGuests.of(flags))
	crowd.finish()
	return crowd


func test_every_group_has_a_place_beside_the_way_and_none_stands_on_it() -> void:
	var crowd: GlassCrowd = _crowd([])
	for group: int in Catalog.airports().size():
		var middle: Vector2 = crowd.middle_of(group)
		var off: float = INF
		for field: Vector2 in _way():
			off = minf(off, field.distance_to(middle))
		assert_float(off).is_between(1.5, 4.0)
		for other: int in group:
			assert_float(crowd.middle_of(other).distance_to(middle)).is_greater(3.0)


func test_the_bag_comes_to_one_after_the_other() -> void:
	var crowd: GlassCrowd = _crowd(["violin_home"])
	var gone: float = 0.0
	var passed: PackedInt32Array = []
	for field: Vector2 in _way():
		var next: float = crowd.gone_at(field, gone)
		assert_float(next).is_greater_equal(gone)
		gone = next
		crowd.watch(field, gone, field, 100.0, 0.5)
		if passed.is_empty() or passed[-1] != crowd.passed(gone):
			passed.append(crowd.passed(gone))
	assert_array(passed).is_equal(range(passed[0], 9))
