extends GdUnitTestSuite


func test_signs_with_room_stay_where_they_are() -> void:
	var boxes: Array[Rect2] = [Rect2(0, 0, 40, 20), Rect2(100, 0, 40, 20), Rect2(0, 60, 40, 20)]
	assert_array(SignLayout.arrange(boxes)).is_equal(PackedFloat32Array([0.0, 0.0, 0.0]))


func test_the_sign_behind_moves_up_until_nothing_overlaps() -> void:
	var boxes: Array[Rect2] = [Rect2(10, 90, 40, 20), Rect2(0, 100, 40, 20)]
	var lifts: PackedFloat32Array = SignLayout.arrange(boxes)
	assert_float(lifts[1]).is_equal(0.0)
	assert_float(lifts[0]).is_greater(0.0)
	var moved: Rect2 = boxes[0]
	moved.position.y -= lifts[0]
	assert_bool(moved.intersects(boxes[1])).is_false()


func test_a_crowd_shows_what_fits_and_hides_the_rest() -> void:
	var boxes: Array[Rect2] = []
	for index: int in 12:
		boxes.append(Rect2(index * 8.0, 100.0 + index, 40.0, 20.0))
	var lifts: PackedFloat32Array = SignLayout.arrange(boxes)
	var shown: Array[Rect2] = []
	for index: int in boxes.size():
		if lifts[index] == SignLayout.NO_ROOM:
			continue
		var place: Rect2 = boxes[index]
		place.position.y -= lifts[index]
		for other: Rect2 in shown:
			assert_bool(place.intersects(other)).is_false()
		shown.append(place)
	assert_int(shown.size()).is_between(4, 11)
