extends GdUnitTestSuite

## The logo of the engine never stands for the game: not on the exe, not on the window or the
## taskbar, not on the first screen. tools/check_exe.py looks at the finished exe.

const PRESETS: String = "res://export_presets.cfg"


func test_the_window_and_the_first_screen_have_our_own_picture() -> void:
	assert_bool(ProjectSettings.get_setting("application/boot_splash/show_image")).is_true()
	for setting: String in ["application/config/icon", "application/boot_splash/image"]:
		var picture: String = ProjectSettings.get_setting(setting, "")
		assert_str(picture).starts_with("res://assets/icon/")
		assert_bool(FileAccess.file_exists(picture)).is_true()


func test_every_windows_build_carries_our_icon_and_name() -> void:
	var presets: ConfigFile = ConfigFile.new()
	assert_int(presets.load(PRESETS)).is_equal(OK)
	var game: String = ProjectSettings.get_setting("application/config/name")
	var checked: int = 0
	for section: String in presets.get_sections():
		if presets.get_value(section, "platform", "") != "Windows Desktop":
			continue
		var options: String = section + ".options"
		var icon: String = presets.get_value(options, "application/icon", "")
		assert_bool(presets.get_value(options, "application/modify_resources", false)).is_true()
		assert_str(icon).is_equal(ProjectSettings.get_setting("application/config/icon"))
		for key: String in ["product_name", "file_description"]:
			var words: String = presets.get_value(options, "application/" + key, "")
			assert_str(words).starts_with(game)
		# Empty means the version of the project, so that there is only one place for it.
		for key: String in ["file_version", "product_version"]:
			assert_str(presets.get_value(options, "application/" + key, "")).is_empty()
		checked += 1
	assert_int(checked).is_greater(0)
