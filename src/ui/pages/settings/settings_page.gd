class_name SettingsPage
extends BoardPage
## Settings from the main menu and from the pause, on four sheets. Every change applies at once;
## the file is written when the page closes.

const WIDTH: float = 1240.0
const SHEET_HEIGHT: float = 560.0
const LEAST_HEIGHT: float = 240.0
## Head, tabs, foot and board.
const AROUND: float = 360.0
const UI_SCALES: Array[float] = [0.8, 0.9, 1.0, 1.1, 1.25, 1.5]
const LANGUAGE_CODES: PackedStringArray = ["", "en", "sk"]
const LANGUAGE_NAMES: PackedStringArray = ["SETTINGS_LANGUAGE_SYSTEM", "English", "Slovenčina"]
const WINDOW_MODES: PackedStringArray = [
	"SETTINGS_WINDOW_WINDOWED", "SETTINGS_WINDOW_BORDERLESS", "SETTINGS_WINDOW_FULLSCREEN"
]
const QUALITIES: PackedStringArray = [
	"SETTINGS_QUALITY_LOW", "SETTINGS_QUALITY_MEDIUM", "SETTINGS_QUALITY_HIGH"
]
const MACHINE_SOUNDS: PackedStringArray = ["SETTINGS_MACHINE_TONES", "SETTINGS_MACHINE_WORKSHOP"]
const TABS: Array[StringName] = [&"sound", &"picture", &"game", &"controls"]

var _report: Callable
var _rows: SettingsRows
var _tabs: Dictionary[StringName, Button] = {}
var _keys: KeyTable
var _open: StringName = TABS[0]


## `report` hands in a problem, with the open airport where there is one.
static func create(report: Callable = HandIn.report) -> SettingsPage:
	var page: SettingsPage = SettingsPage.new()
	page.name = "SettingsPage"
	page.width = WIDTH
	page._report = report
	page.process_mode = Node.PROCESS_MODE_ALWAYS
	return page


func is_listening() -> bool:
	return _keys != null and _keys.is_listening()


func tab_of(id: StringName) -> Button:
	return _tabs[id]


func show_tab(id: StringName) -> void:
	_open = id
	for other: StringName in _tabs:
		_tabs[other].set_pressed_no_signal(other == id)
	Ui.clear(body)
	_keys = null
	_scroll.scroll_vertical = 0
	_rows = SettingsRows.new()
	body.add_child(_rows)
	match id:
		&"sound":
			_fill_sound()
		&"picture":
			_fill_picture()
		&"game":
			_fill_game()
		_:
			_fill_controls()
	first = _rows.first
	if is_shown:
		UiOverlay.focus(first)


func finish() -> void:
	Settings.save()
	super()


func _unhandled_input(event: InputEvent) -> void:
	var way: int = _way_of(event)
	if way == 0:
		super(event)
		return
	get_viewport().set_input_as_handled()
	Audio.play(&"ui_click")
	show_tab(TABS[posmod(TABS.find(_open) + way, TABS.size())])


## The shoulder buttons and the page keys turn the sheets.
static func _way_of(event: InputEvent) -> int:
	if event.is_action_pressed(&"ui_page_down"):
		return 1
	if event.is_action_pressed(&"ui_page_up"):
		return -1
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	if pad == null or not pad.pressed:
		return 0
	return (
		int(pad.button_index == JOY_BUTTON_RIGHT_SHOULDER)
		- int(pad.button_index == JOY_BUTTON_LEFT_SHOULDER)
	)


func _build() -> void:
	_title("SETTINGS_TITLE")
	var row: HBoxContainer = Ui.row(head, 8)
	for id: StringName in TABS:
		var words: String = "SETTINGS_TAB_" + String(id).to_upper()
		var tab: Button = Ui.button(row, words, &"SheetTab", show_tab.bind(id))
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tabs[id] = tab
	body.add_theme_constant_override("separation", 0)
	Ui.button(foot, "SETTINGS_RESET", &"RiskButton", _on_reset)
	Ui.button(foot, "PROBLEM_REPORT", &"PlainButton", _report)
	_push()
	Ui.button(foot, "SETTINGS_DONE", &"GoButton", finish)
	show_tab(_open)


## All sheets are as high, so that nothing jumps when they turn, but no higher than there is room.
func _fit() -> void:
	if body != null:
		body.custom_minimum_size.y = clampf(size.y - AROUND, LEAST_HEIGHT, SHEET_HEIGHT)
	super()


func _fill_sound() -> void:
	var data: SettingsData = Settings.data
	_rows.slider("SETTINGS_MASTER", data.master_volume, Settings.set_master_volume)
	_rows.slider("SETTINGS_MUSIC", data.music_volume, Settings.set_music_volume)
	_rows.slider("SETTINGS_MACHINE", data.machine_volume, Settings.set_machine_volume)
	_rows.slider("SETTINGS_SIGNALS", data.signal_volume, Settings.set_signal_volume)
	_rows.slider("SETTINGS_INTERFACE", data.interface_volume, Settings.set_interface_volume)
	_rows.cycle("SETTINGS_MACHINE_SOUND", MACHINE_SOUNDS, data.machine_sound, _on_machine_sound)
	_rows.switch("SETTINGS_QUIET_NIGHTS", data.quiet_nights, Settings.set_quiet_nights)
	_rows.switch("SETTINGS_MONO", data.mono, Settings.set_mono)
	_rows.switch("SETTINGS_CAPTIONS", data.captions, Settings.set_captions)


func _fill_picture() -> void:
	var data: SettingsData = Settings.data
	_rows.cycle("SETTINGS_WINDOW_MODE", WINDOW_MODES, data.window_mode, _on_window_mode)
	_rows.cycle("SETTINGS_QUALITY", QUALITIES, data.quality, _on_quality)
	_rows.switch("SETTINGS_VSYNC", data.vsync, Settings.set_vsync)


func _fill_game() -> void:
	var data: SettingsData = Settings.data
	var language: int = maxi(LANGUAGE_CODES.find(data.language), 0)
	_rows.cycle("SETTINGS_LANGUAGE", LANGUAGE_NAMES, language, _on_language)
	var scales: PackedStringArray = PackedStringArray()
	for share: float in UI_SCALES:
		scales.append("%d%%" % roundi(share * 100.0))
	_rows.cycle("SETTINGS_UI_SCALE", scales, _nearest_scale(data.ui_scale), _on_ui_scale)
	var sample: LookSample = LookSample.new()
	_rows.switch(
		"SETTINGS_COLOR_SAFE",
		data.color_safe_palette,
		func(is_on: bool) -> void:
			Settings.set_color_safe_palette(is_on)
			sample.refresh()
	)
	_rows.add("SETTINGS_SAMPLE", sample)
	_rows.switch("SETTINGS_REDUCED_MOTION", data.reduced_motion, Settings.set_reduced_motion)
	_rows.switch("SETTINGS_RULE_PAUSE", data.rule_pause, Settings.set_rule_pause)
	_rows.switch("SETTINGS_CLICK_TO_DRAG", data.click_to_drag, Settings.set_click_to_drag)


func _fill_controls() -> void:
	_rows.switch("SETTINGS_PART_KEYS", Settings.data.part_keys, Settings.set_part_keys)
	_keys = KeyTable.new()
	body.add_child(_keys)


func _on_window_mode(index: int) -> void:
	Settings.set_window_mode(index as SettingsData.WindowMode)


func _on_machine_sound(index: int) -> void:
	Settings.set_machine_sound(index as SettingsData.MachineSound)


func _on_quality(index: int) -> void:
	Settings.set_quality(index as SettingsData.Quality)


func _on_ui_scale(index: int) -> void:
	Settings.set_ui_scale(UI_SCALES[index])


func _on_language(index: int) -> void:
	Settings.set_language(LANGUAGE_CODES[index])


func _on_reset() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.warn(
		"SETTINGS_RESET_TITLE", "SETTINGS_RESET_TEXT", "SETTINGS_RESET_CONFIRM"
	)
	UiOverlay.open(self, dialog, get_parent())
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				Settings.reset_to_defaults()
				show_tab(_open)
				Events.toast_requested.emit("TOAST_SETTINGS_RESET")
	)


static func _nearest_scale(value: float) -> int:
	var best: int = 0
	for index: int in UI_SCALES.size():
		if absf(UI_SCALES[index] - value) < absf(UI_SCALES[best] - value):
			best = index
	return best
