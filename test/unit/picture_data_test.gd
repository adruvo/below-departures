extends GdUnitTestSuite


func _stored(data: PictureData) -> PictureData:
	var config: ConfigFile = ConfigFile.new()
	data.write_config(config)
	var read: PictureData = PictureData.new()
	read.read_config(config)
	return read


func test_every_value_is_kept() -> void:
	var data: PictureData = PictureData.new()
	data.window_mode = PictureData.WindowMode.BORDERLESS_FULLSCREEN
	data.monitor = 1
	data.vsync = false
	data.frame_limit = 90
	data.scale = 0.67
	data.shadows = PictureData.Shadows.NONE
	data.smoothing = PictureData.Smoothing.GOOD
	data.fine_light = false
	var read: PictureData = _stored(data)
	assert_int(read.window_mode).is_equal(PictureData.WindowMode.BORDERLESS_FULLSCREEN)
	assert_int(read.monitor).is_equal(1)
	assert_bool(read.vsync).is_false()
	assert_int(read.frame_limit).is_equal(90)
	assert_bool(read.looks_like(data)).is_true()


func test_a_level_sets_the_details_and_a_detail_makes_it_your_own() -> void:
	var data: PictureData = PictureData.new()
	for level: PictureData.Quality in [
		PictureData.Quality.LOW, PictureData.Quality.MEDIUM, PictureData.Quality.HIGH
	]:
		data.set_quality(level)
		assert_int(data.quality()).is_equal(level)
		assert_int(_stored(data).quality()).is_equal(level)
	data.shadows = PictureData.Shadows.NONE
	assert_int(data.quality()).is_equal(PictureData.Quality.OWN)
	data.set_quality(PictureData.Quality.OWN)
	assert_int(data.shadows).is_equal(PictureData.Shadows.NONE)


func test_the_one_level_of_old_files_becomes_its_details() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("video", "quality", 0)
	var data: PictureData = PictureData.new()
	data.read_config(config)
	assert_int(data.quality()).is_equal(PictureData.Quality.LOW)


func test_nonsense_in_the_file_is_no_picture() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("video", "window_mode", 42)
	config.set_value("video", "monitor", -7)
	config.set_value("video", "vsync", "yes")
	config.set_value("video", "frame_limit", 7)
	config.set_value("video", "scale", 99.0)
	config.set_value("video", "shadows", "many")
	config.set_value("video", "smoothing", -1)
	var data: PictureData = PictureData.new()
	data.read_config(config)
	assert_int(data.window_mode).is_equal(PictureData.WindowMode.EXCLUSIVE_FULLSCREEN)
	assert_int(data.monitor).is_equal(PictureData.ANY_MONITOR)
	assert_bool(data.vsync).is_true()
	assert_int(data.frame_limit).is_equal(0)
	assert_float(data.scale).is_equal(1.5)
	assert_int(data.shadows).is_equal(PictureData.Shadows.HIGH)
	assert_int(data.smoothing).is_equal(PictureData.Smoothing.NONE)
	config.set_value("video", "scale", NAN)
	data.read_config(config)
	assert_float(data.scale).is_equal(1.5)


func test_the_first_picture_suits_the_machine() -> void:
	var data: PictureData = PictureData.new()
	data.suit(PictureData.Machine.STEAM_DECK, true)
	assert_int(data.frame_limit).is_equal(40)
	assert_float(data.scale).is_equal(1.0)
	assert_int(data.window_mode).is_equal(PictureData.WindowMode.BORDERLESS_FULLSCREEN)
	data = PictureData.new()
	data.suit(PictureData.Machine.SMALL_CARD, false)
	assert_int(data.quality()).is_equal(PictureData.Quality.LOW)
	assert_int(data.window_mode).is_equal(PictureData.WindowMode.WINDOWED)
	data.suit(PictureData.Machine.BIG_CARD, true)
	assert_int(data.quality()).is_equal(PictureData.Quality.HIGH)


func test_machines_are_known_by_their_card() -> void:
	var big: RenderingDevice.DeviceType = RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	var small: RenderingDevice.DeviceType = RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	var deck: String = "AMD Custom GPU 0405 (RADV VANGOGH)"
	assert_int(Hardware.judge(false, deck, small)).is_equal(PictureData.Machine.STEAM_DECK)
	assert_int(Hardware.judge(true, "", small)).is_equal(PictureData.Machine.STEAM_DECK)
	assert_int(Hardware.judge(false, "A", big)).is_equal(PictureData.Machine.BIG_CARD)
	assert_int(Hardware.judge(false, "A", small)).is_equal(PictureData.Machine.SMALL_CARD)
	assert_int(Hardware.judge(false, "", RenderingDevice.DEVICE_TYPE_CPU)).is_equal(
		PictureData.Machine.UNKNOWN
	)
	assert_bool(Hardware.is_at_home()).is_false()


func test_the_levels_reach_the_engine() -> void:
	var screen: SubViewport = auto_free(SubViewport.new())
	var data: PictureData = PictureData.new()
	data.set_quality(PictureData.Quality.LOW)
	PictureLevels.dress(screen, data)
	assert_int(screen.msaa_3d).is_equal(Viewport.MSAA_DISABLED)
	assert_int(screen.screen_space_aa).is_equal(Viewport.SCREEN_SPACE_AA_FXAA)
	assert_float(screen.scaling_3d_scale).is_equal(0.75)
	assert_int(screen.scaling_3d_mode).is_equal(Viewport.SCALING_3D_MODE_FSR)
	data.set_quality(PictureData.Quality.HIGH)
	data.scale = 1.5
	PictureLevels.dress(screen, data)
	assert_int(screen.msaa_3d).is_equal(Viewport.MSAA_4X)
	assert_int(screen.screen_space_aa).is_equal(Viewport.SCREEN_SPACE_AA_DISABLED)
	assert_int(screen.scaling_3d_mode).is_equal(Viewport.SCALING_3D_MODE_BILINEAR)
