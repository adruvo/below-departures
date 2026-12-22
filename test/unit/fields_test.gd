extends GdUnitTestSuite


func test_numbers_from_json_become_whole() -> void:
	var data: Dictionary = {"count": 3.0, "share": 0.25, "yes": true, "one": 1}
	assert_int(Fields.whole(data, "count")).is_equal(3)
	assert_float(Fields.number(data, "share")).is_equal(0.25)
	assert_bool(Fields.flag(data, "yes")).is_true()
	assert_bool(Fields.flag(data, "one")).is_false()
	assert_bool(Fields.flag(data, "missing")).is_false()


func test_places() -> void:
	var data: Dictionary = {"cell": [4.0, 7.0], "list": [1, 2], "group": {"a": 1}}
	assert_vector(Fields.cell(data)).is_equal(Vector2i(4, 7))
	assert_array(Fields.list(data, "list")).has_size(2)
	assert_dict(Fields.group(data, "group")).contains_keys(["a"])
	assert_object(Fields.area([1.0, 2.0, 3.0, 4.0])).is_equal(Rect2(1.0, 2.0, 3.0, 4.0))
