extends GdUnitTestSuite

const PICTURE: Rect2 = Rect2(0.0, 0.0, 400.0, 300.0)


func _arrange(boxes: Array[Rect2], panels: Array[Rect2] = []) -> PackedVector2Array:
	return SignLayout.new(PICTURE, panels).place(boxes)


func test_signs_with_room_stay_where_they_are() -> void:
	var boxes: Array[Rect2] = [Rect2(0, 0, 40, 20), Rect2(100, 0, 40, 20), Rect2(0, 60, 40, 20)]
	assert_array(_arrange(boxes)).is_equal(
		PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	)


func test_the_sign_behind_moves_up_until_nothing_overlaps() -> void:
	var boxes: Array[Rect2] = [Rect2(10, 90, 40, 20), Rect2(0, 100, 40, 20)]
	var shifts: PackedVector2Array = _arrange(boxes)
	assert_float(shifts[1].y).is_equal(0.0)
	assert_float(shifts[0].y).is_less(0.0)
	var moved: Rect2 = boxes[0]
	moved.position += shifts[0]
	assert_bool(moved.intersects(boxes[1])).is_false()


func test_a_crowd_shows_what_fits_and_hides_the_rest() -> void:
	var boxes: Array[Rect2] = []
	for index: int in 12:
		boxes.append(Rect2(index * 8.0, 100.0 + index, 40.0, 20.0))
	var shifts: PackedVector2Array = _arrange(boxes)
	var shown: Array[Rect2] = []
	for index: int in boxes.size():
		if shifts[index] == SignLayout.NO_ROOM:
			continue
		var place: Rect2 = boxes[index]
		place.position += shifts[index]
		for other: Rect2 in shown:
			assert_bool(place.intersects(other)).is_false()
		shown.append(place)
	assert_int(shown.size()).is_between(4, 11)


func test_a_sign_at_the_edge_moves_into_the_picture() -> void:
	var boxes: Array[Rect2] = [Rect2(380, 100, 36, 20), Rect2(410, 200, 40, 20)]
	var shifts: PackedVector2Array = _arrange(boxes)
	assert_vector(shifts[0]).is_equal(Vector2(-16.0, 0.0))
	assert_vector(shifts[1]).is_equal(SignLayout.NO_ROOM)


func test_no_sign_lies_under_a_panel() -> void:
	var boxes: Array[Rect2] = [Rect2(20, 45, 40, 20), Rect2(20, 260, 40, 20)]
	var shifts: PackedVector2Array = _arrange(boxes, [Rect2(0, 0, 100, 60), Rect2(0, 275, 400, 25)])
	assert_vector(shifts[0]).is_equal(SignLayout.NO_ROOM)
	assert_float(shifts[1].y).is_less(0.0)
