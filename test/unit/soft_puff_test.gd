extends GdUnitTestSuite

## Clouds of smoke and fog are round: a rim that can be seen makes squares in the air.


func test_a_puff_fades_to_nothing_at_its_rim() -> void:
	var image: Image = SoftPuff.picture().get_image()
	var last: Vector2i = image.get_size() - Vector2i.ONE
	var middle: Vector2i = image.get_size() / 2
	assert_float(image.get_pixelv(middle).a).is_greater(0.9)
	for at: Vector2i in [
		Vector2i.ZERO, last, Vector2i(last.x, 0), Vector2i(0, middle.y), Vector2i(middle.x, last.y)
	]:
		assert_float(image.get_pixelv(at).a).is_less(0.05)
	var before: float = 1.0
	for x: int in range(middle.x, last.x):
		var alpha: float = image.get_pixel(x, middle.y).a
		assert_float(alpha).is_less_equal(before)
		before = alpha
