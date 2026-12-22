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


func test_low_quality_thins_out_what_is_in_the_air() -> void:
	Settings.use_path(create_temp_dir("soft_puff").path_join("settings.cfg"))
	var before: SettingsData.Quality = Settings.data.quality
	var cloud: GPUParticles3D = auto_free(GPUParticles3D.new())
	Settings.data.quality = SettingsData.Quality.LOW
	SoftPuff.thin_out(cloud)
	assert_float(cloud.amount_ratio).is_equal_approx(SoftPuff.LOW_SHARE, 0.001)
	Settings.data.quality = SettingsData.Quality.HIGH
	SoftPuff.thin_out(cloud)
	assert_float(cloud.amount_ratio).is_equal_approx(1.0, 0.001)
	assert_bool(cloud.is_in_group(SoftPuff.IN_THE_AIR)).is_true()
	Settings.data.quality = before
