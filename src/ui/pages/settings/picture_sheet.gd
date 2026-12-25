class_name PictureSheet
extends HBoxContainer
## The sheet of the settings with everything about the picture: the lines at the left, at the right
## what the change looks like and what it costs.

const PREVIEW: Vector2 = Vector2(440.0, 248.0)
const GAP: int = 28
const BAR_GAP: int = 14
const WINDOW_MODES: PackedStringArray = [
	"SETTINGS_WINDOW_WINDOWED", "SETTINGS_WINDOW_BORDERLESS", "SETTINGS_WINDOW_FULLSCREEN"
]
const QUALITIES: PackedStringArray = [
	"SETTINGS_QUALITY_LOW", "SETTINGS_QUALITY_MEDIUM", "SETTINGS_QUALITY_HIGH"
]
const OWN: String = "SETTINGS_QUALITY_OWN"
const SHADOWS: PackedStringArray = [
	"SETTINGS_OFF", "SETTINGS_SHADOWS_LOW", "SETTINGS_SHADOWS_MEDIUM", "SETTINGS_SHADOWS_HIGH"
]
const SMOOTHINGS: PackedStringArray = ["SETTINGS_OFF", "FXAA", "MSAA 2x", "MSAA 4x"]

var rows: SettingsRows = SettingsRows.new()

var _quality: OptionCycle
var _scale: OptionCycle
var _shadows: OptionCycle
var _smoothing: OptionCycle
var _fine_light: SwitchLine
var _preview: PicturePreview = PicturePreview.new()
var _hint: Label
var _meter: CardMeter = CardMeter.new()


func _init() -> void:
	add_theme_constant_override("separation", GAP)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var clear: MarginContainer = MarginContainer.new()
	clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear.add_theme_constant_override("margin_right", BAR_GAP)
	scroll.add_child(clear)
	clear.add_child(rows)
	rows.looked_at.connect(_explain)
	_fill_window()
	_fill_world()
	var side: VBoxContainer = Ui.column(self, 14)
	side.custom_minimum_size.x = PREVIEW.x
	_preview.custom_minimum_size = PREVIEW
	side.add_child(_preview)
	_hint = Ui.paragraph(side, "", &"PaperBody", PREVIEW.x)
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	side.add_child(_meter)


func _ready() -> void:
	_preview.visible = _preview.has_hall()
	_show_values()
	_explain("SETTINGS_QUALITY")
	get_tree().root.size_changed.connect(_show_values)


## What a line is for and what it costs.
func hint_text() -> String:
	return _hint.text


func _fill_window() -> void:
	var picture: PictureData = Settings.data.picture
	rows.cycle(
		"SETTINGS_WINDOW_MODE",
		WINDOW_MODES,
		picture.window_mode,
		func(index: int) -> void:
			_window(
				func(data: PictureData) -> void: data.window_mode = index as PictureData.WindowMode
			)
	)
	var monitors: PackedStringArray = GameWindow.monitors()
	if monitors.size() > 1:
		rows.cycle(
			"SETTINGS_MONITOR",
			monitors,
			GameWindow.monitor(),
			func(index: int) -> void: _window(func(data: PictureData) -> void: data.monitor = index)
		)
	var limits: PackedStringArray = PackedStringArray()
	for limit: int in PictureData.LIMITS:
		limits.append(str(limit) if limit > 0 else "SETTINGS_FRAME_LIMIT_NONE")
	rows.cycle(
		"SETTINGS_FRAME_LIMIT",
		limits,
		PictureData.LIMITS.find(picture.frame_limit),
		func(index: int) -> void:
			_window(func(data: PictureData) -> void: data.frame_limit = PictureData.LIMITS[index])
	)
	rows.switch(
		"SETTINGS_VSYNC",
		picture.vsync,
		func(is_on: bool) -> void: _window(func(data: PictureData) -> void: data.vsync = is_on)
	)


func _fill_world() -> void:
	_quality = rows.cycle(
		"SETTINGS_QUALITY",
		QUALITIES,
		0,
		func(index: int) -> void:
			_change(func(data: PictureData) -> void: data.set_quality(index as PictureData.Quality))
	)
	_scale = rows.cycle(
		"SETTINGS_RENDER",
		PackedStringArray(),
		0,
		func(index: int) -> void:
			_change(func(data: PictureData) -> void: data.scale = PictureData.SCALES[index])
	)
	_shadows = rows.cycle(
		"SETTINGS_SHADOWS",
		SHADOWS,
		0,
		func(index: int) -> void:
			_change(func(data: PictureData) -> void: data.shadows = index as PictureData.Shadows)
	)
	_smoothing = rows.cycle(
		"SETTINGS_SMOOTHING",
		SMOOTHINGS,
		0,
		func(index: int) -> void:
			_change(
				func(data: PictureData) -> void: data.smoothing = index as PictureData.Smoothing
			)
	)
	_fine_light = rows.switch(
		"SETTINGS_FINE_LIGHT",
		true,
		func(is_on: bool) -> void: _change(func(data: PictureData) -> void: data.fine_light = is_on)
	)


func _window(change: Callable) -> void:
	Settings.set_window(change)
	_meter.begin_again()


func _change(change: Callable) -> void:
	_preview.keep_old()
	Settings.set_picture(change)
	_preview.show_new()
	_meter.begin_again()
	_show_values()


## One level changes four lines, and one line can make the level the player's own.
func _show_values() -> void:
	var picture: PictureData = Settings.data.picture
	var level: PictureData.Quality = picture.quality()
	var levels: PackedStringArray = QUALITIES.duplicate()
	if level == PictureData.Quality.OWN:
		levels.append(OWN)
	_quality.set_options(levels, level)
	_scale.set_options(_resolutions(), _nearest(picture.scale))
	_shadows.set_options(SHADOWS, picture.shadows)
	_smoothing.set_options(SMOOTHINGS, picture.smoothing)
	_fine_light.set_pressed_no_signal(picture.fine_light)
	_fine_light.text = SettingsRows.word(picture.fine_light)


func _explain(title: String) -> void:
	var rate: int = roundi(DisplayServer.screen_get_refresh_rate())
	var words: String = tr(title + "_HINT")
	_hint.text = words.format({"rate": rate if rate > 0 else 60})


## In pixels, as players know it.
static func _resolutions() -> PackedStringArray:
	var window: Vector2 = (Engine.get_main_loop() as SceneTree).root.size
	var names: PackedStringArray = PackedStringArray()
	for share: float in PictureData.SCALES:
		var pixels: Vector2i = Vector2i((window * share).round())
		names.append("%d x %d (%d%%)" % [pixels.x, pixels.y, roundi(share * 100.0)])
	return names


static func _nearest(scale: float) -> int:
	var best: int = 0
	for index: int in PictureData.SCALES.size():
		if absf(PictureData.SCALES[index] - scale) < absf(PictureData.SCALES[best] - scale):
			best = index
	return best
