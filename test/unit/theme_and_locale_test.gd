extends GdUnitTestSuite

## 12 pixels on a screen of 1280x800.
const MIN_FONT_SIZE: int = 18
const READABLE: float = 4.5
## Beginnings of keys that no page reads yet.
const WAITING: Array[String] = ["WISH_", "SLIP_", "HEADLINE_", "EVENING_", "PERSON_"]


func after_test() -> void:
	Palette.color_safe = false


func _csv_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var file: FileAccess = FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() > 1:
			rows.append(row)
	return rows


func _source_text(dir_path: String) -> String:
	var text: String = ""
	for file: String in DirAccess.get_files_at(dir_path):
		if file.get_extension() in ["gd", "tscn", "json"]:
			text += FileAccess.get_file_as_string(dir_path.path_join(file))
	for dir: String in DirAccess.get_directories_at(dir_path):
		text += _source_text(dir_path.path_join(dir))
	return text


func test_palette_color_safe_variant_avoids_red_and_green() -> void:
	var normal_negative: Color = Palette.negative()
	Palette.color_safe = true
	assert_object(Palette.negative()).is_not_equal(normal_negative)
	assert_float(Palette.positive().b).is_greater(Palette.positive().r)
	assert_float(Palette.negative().b).is_less(0.2)


func test_text_colors_have_enough_contrast() -> void:
	assert_float(_contrast(Palette.TEXT, Palette.SURFACE)).is_greater(7.0)
	assert_float(_contrast(Palette.TEXT_DIM, Palette.SURFACE)).is_greater(4.5)
	assert_float(_contrast(Palette.ACCENT_TEXT, Palette.ACCENT)).is_greater(7.0)
	assert_float(_contrast(Palette.ACCENT, Palette.BACKGROUND)).is_greater(4.5)


## Every text of the new materials on everything it stands on.
func test_materials_can_be_read() -> void:
	for is_safe: bool in [false, true]:
		Palette.color_safe = is_safe
		var paper: Array[Color] = [Tokens.PAPER, Tokens.PAPER_HIGH]
		_check_reading([Tokens.INK, Tokens.INK_SOFT, Tokens.STAMP_BLUE], paper)
		paper.append_array([Tokens.CHOSEN_ROW, Tokens.PAPER_LOW])
		_check_reading([Tokens.good(), Tokens.bad()], paper)
		_check_reading([Tokens.INK], [Tokens.PAPER_LOW, Tokens.CHOSEN_ROW, Tokens.LOADED])
		_check_reading([Tokens.INK_SOFT], [Tokens.PAPER_LOW, Tokens.CHOSEN_ROW])
		_check_reading(
			[Tokens.CREAM, Tokens.CREAM_DIM, Tokens.GO, Tokens.good_light(), Tokens.bad_light()],
			[Tokens.CASE, Tokens.CASE_RAISED, Tokens.FLAP_TOP]
		)
		_check_reading([Tokens.CREAM], [Tokens.CASE_EDGE, Tokens.BLUEPRINT])
		_check_reading([Tokens.GO_INK], [Tokens.GO, Tokens.GO_HIGH])
		_check_reading([Tokens.CARD_INK, Tokens.INK], [Tokens.CARD_HIGH, Tokens.CARD_LOW])
		_check_reading([Color.WHITE], [Tokens.ALARM])


## The case lets the hall shine through a little: over the brightest floor it still reads.
func test_the_case_can_be_read_over_a_white_floor() -> void:
	var over: Color = Color.WHITE.lerp(Tokens.CASE, Tokens.CASE_COVER)
	_check_reading([Tokens.CREAM, Tokens.CREAM_DIM, Tokens.GO], [over])


func _check_reading(inks: Array[Color], grounds: Array[Color]) -> void:
	for ink: Color in inks:
		for ground: Color in grounds:
			(
				assert_float(_contrast(ink, ground))
				. override_failure_message(
					(
						"%s on %s: %.2f"
						% [ink.to_html(false), ground.to_html(false), _contrast(ink, ground)]
					)
				)
				. is_greater_equal(READABLE)
			)


func _contrast(a: Color, b: Color) -> float:
	var light: float = maxf(_luminance(a), _luminance(b))
	var dark: float = minf(_luminance(a), _luminance(b))
	return (light + 0.05) / (dark + 0.05)


## Relative luminance as WCAG defines it.
func _luminance(color: Color) -> float:
	var linear: Color = color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func test_theme_builder_defines_every_used_variation() -> void:
	var theme: Theme = ThemeBuilder.build()
	assert_object(theme.default_font).is_not_null()
	assert_int(theme.default_font_size).is_greater_equal(MIN_FONT_SIZE)
	var source: String = _source_text("res://src")
	var regex: RegEx = RegEx.create_from_string('theme_type_variation = &"(\\w+)"')
	var used: Dictionary[String, bool] = {}
	for found: RegExMatch in regex.search_all(source):
		used[found.get_string(1)] = true
	assert_int(used.size()).is_greater(5)
	for variation: String in used:
		assert_str(String(theme.get_type_variation_base(variation))).is_not_empty()


func test_theme_fonts_are_readable_on_steam_deck() -> void:
	# 1280x800 shows the 1920x1080 base at 2/3 size.
	var theme: Theme = ThemeBuilder.build()
	for type: String in theme.get_font_size_type_list():
		for item: String in theme.get_font_size_list(type):
			assert_int(theme.get_font_size(item, type)).is_greater_equal(MIN_FONT_SIZE)


func test_theme_has_visible_focus_states() -> void:
	var theme: Theme = ThemeBuilder.build()
	for type: String in theme.get_type_variation_list("Button"):
		if type == "MenuRow" or not theme.has_stylebox("focus", type):
			continue
		assert_object(theme.get_stylebox("focus", type)).is_instanceof(FocusRing)
	assert_object(theme.get_icon("grabber_highlight", "HSlider")).is_not_null()


func test_saved_theme_resource_matches_builder() -> void:
	var saved: Theme = load("res://src/ui/theme/main_theme.tres")
	var built: Theme = ThemeBuilder.build()
	assert_int(saved.default_font_size).is_equal(built.default_font_size)
	assert_array(Array(saved.get_type_list())).contains_exactly_in_any_order(
		Array(built.get_type_list())
	)
	var saved_button: StyleBoxFlat = saved.get_stylebox("normal", "GoButton")
	var built_button: StyleBoxFlat = built.get_stylebox("normal", "GoButton")
	assert_object(saved_button.bg_color).is_equal(built_button.bg_color)
	assert_str(str(ProjectSettings.get_setting("gui/theme/custom"))).is_equal(
		"res://src/ui/theme/main_theme.tres"
	)


## A yellow button is the way on, so it differs from every other one, pressed or not.
func test_buttons_have_a_face_for_every_state() -> void:
	var theme: Theme = Theme.new()
	ButtonStyles.add_to(theme)
	for type: String in ["GoButton", "PlainButton", "LooseButton", "RowButton"]:
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			assert_bool(theme.has_stylebox(state, type)).is_true()
		var still: StyleBox = theme.get_stylebox("normal", type)
		assert_object(theme.get_stylebox("pressed", type)).is_not_same(still)


func test_theme_icons() -> void:
	var knob: ImageTexture = ThemeIcons.knob(32, Color.WHITE, Color.BLACK)
	assert_object(knob.get_size()).is_equal(Vector2(32.0, 32.0))
	var knob_image: Image = knob.get_image()
	assert_float(knob_image.get_pixel(0, 0).a).is_equal(0.0)
	assert_float(knob_image.get_pixel(16, 16).a).is_equal(1.0)


func test_font_licenses_are_shipped() -> void:
	for file: String in CreditsPage.FONT_LICENCES:
		assert_str(FileAccess.get_file_as_string(file)).contains("SIL OPEN FONT LICENSE")
	for file: String in [ThemeBuilder.FONT_PATH, ThemeBuilder.MONO_PATH, MaterialStyles.BITTER]:
		assert_bool(ResourceLoader.exists(file)).is_true()


func test_csv_has_en_and_sk_for_every_key() -> void:
	var rows: Array[PackedStringArray] = _csv_rows()
	assert_array(Array(rows[0])).is_equal(["keys", "en", "sk"])
	var seen: Dictionary[String, bool] = {}
	for index: int in range(1, rows.size()):
		var row: PackedStringArray = rows[index]
		assert_int(row.size()).is_equal(3)
		assert_str(row[1]).override_failure_message("missing en for " + row[0]).is_not_empty()
		assert_str(row[2]).override_failure_message("missing sk for " + row[0]).is_not_empty()
		assert_bool(seen.has(row[0])).override_failure_message("duplicate " + row[0]).is_false()
		seen[row[0]] = true
	assert_int(seen.size()).is_greater(50)


func test_every_key_used_in_code_is_translated() -> void:
	var keys: Dictionary[String, bool] = {}
	for row: PackedStringArray in _csv_rows():
		keys[row[0]] = true
	var prefixes: String = "MENU|COMMON|QUIT|HINT|SETTINGS|ACTION|PAUSE|GAME|TOAST"
	var regex: RegEx = RegEx.create_from_string('"((?:%s)_[A-Z0-9_]+)"' % prefixes)
	var found_keys: int = 0
	for found: RegExMatch in regex.search_all(_source_text("res://src")):
		var key: String = found.get_string(1)
		if key.ends_with("_"):
			continue
		found_keys += 1
		assert_bool(keys.has(key)).override_failure_message("not in strings.csv: " + key).is_true()
	assert_int(found_keys).is_greater(40)
	for action: StringName in Settings.REMAPPABLE_ACTIONS:
		var is_named: bool = keys.has("ACTION_" + String(action).to_upper())
		# These have the name of their part, see ToolCase.later_parts.
		assert_bool(is_named or String(action).begins_with("part_")).is_true()


## Nobody should have to translate what no player reads. Some keys end with an id or a plural.
## Texts of [constant WAITING] are written before the game reads them, see "Evenings and wishes" in
## docs/plan.md.
func test_every_text_is_used() -> void:
	var source: String = _source_text("res://src") + _source_text("res://content")
	var whole: Dictionary[String, bool] = {}
	var beginnings: Array[String] = []
	var regex: RegEx = RegEx.create_from_string('"([A-Z][A-Z0-9_]*)(%s)?')
	for found: RegExMatch in regex.search_all(source):
		var key: String = found.get_string(1)
		whole[key] = true
		if key.ends_with("_") and not beginnings.has(key):
			beginnings.append(key)
	var rows: Array[PackedStringArray] = _csv_rows()
	for index: int in range(1, rows.size()):
		var key: String = rows[index][0]
		var is_used: bool = whole.has(key.trim_suffix("_ONE").trim_suffix("_FEW"))
		# A setting has its explanation beside it, see PictureSheet.
		is_used = is_used or (key.ends_with("_HINT") and whole.has(key.trim_suffix("_HINT")))
		for beginning: String in beginnings:
			is_used = is_used or key.begins_with(beginning)
		var family: String = key.get_slice("_", 0) + "_"
		if WAITING.has(family):
			var what: String = "%s is read now, take %s out of WAITING" % [key, family]
			assert_bool(is_used).override_failure_message(what).is_false()
			continue
		assert_bool(is_used).override_failure_message("nobody reads " + key).is_true()


func test_translations_are_loaded_for_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_str(tr("MENU_PLAY")).is_equal("Play")
	TranslationServer.set_locale("sk")
	assert_str(tr("MENU_PLAY")).is_equal("Hrať")
	TranslationServer.set_locale(before)


func test_a_surface_gives_its_margins_to_what_lies_on_it() -> void:
	var face: StyleBoxFlat = MaterialStyles.box(Color.WHITE, 6)
	var sheet: Surface = Surface.create(face, Color.WHITE, Color.BLACK, Vector2(12.0, 7.0))
	assert_vector(sheet.get_minimum_size()).is_equal(Vector2(24.0, 14.0))
	assert_float(sheet.box.bg_color.r).is_equal_approx(0.5, 0.01)
