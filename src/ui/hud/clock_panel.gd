class_name ClockPanel
extends PanelContainer
## Time of day and how fast it runs. At night the big button that opens the airport.

signal pause_pressed
signal speed_pressed(level: int)
signal ahead_pressed
signal open_pressed

var _day: Label
var _clock: Label
var _speeds: HBoxContainer
var _pause: Button
var _buttons: Array[Button] = []
var _ahead: Button
var _open: Button
var _open_box: HBoxContainer


func _init() -> void:
	theme_type_variation = &"BoardPanel"
	var row: HBoxContainer = Ui.row(self, 18)
	var times: VBoxContainer = Ui.column(row, -8)
	_day = Ui.label(times, "", &"TinyLabel", false)
	_clock = Ui.label(times, "", &"ClockLabel", false)
	_speeds = Ui.row(row, 6)
	_pause = _speed_button("", func() -> void: pause_pressed.emit())
	_pause.icon = Ui.icon("pause")
	for level: int in Pace.SPEEDS.size():
		var text: String = "%dx" % Pace.SPEEDS[level]
		_buttons.append(_speed_button(text, func() -> void: speed_pressed.emit(level)))
	_buttons[-1].tooltip_text = "CLOCK_FASTEST"
	_ahead = _speed_button("", func() -> void: ahead_pressed.emit())
	_ahead.icon = Ui.icon("ahead")
	_ahead.tooltip_text = "CLOCK_AHEAD"
	_open_box = Ui.row(row, 12)
	_open = Ui.button(
		_open_box, "NIGHT_OPEN", &"PrimaryButton", func() -> void: open_pressed.emit()
	)
	_open.focus_mode = Control.FOCUS_NONE
	var hint: HintBar = HintBar.new()
	hint.set_hints([&"time_pause"], [""])
	_open_box.add_child(hint)


func show_time(airport: Airport, pace: Pace, day: int) -> void:
	var is_day: bool = airport.is_day()
	var word: String = "CLOCK_DAY" if is_day else "CLOCK_NIGHT"
	_day.text = tr(word).format({"day": day})
	_clock.visible = is_day
	_clock.text = airport.clock_text(airport.now())
	_speeds.visible = is_day
	_open_box.visible = not is_day
	_pause.set_pressed_no_signal(pace.paused)
	for level: int in _buttons.size():
		var is_mine: bool = level == pace.level and not pace.is_running_ahead
		_buttons[level].set_pressed_no_signal(is_mine and not pace.paused)
	_ahead.set_pressed_no_signal(pace.is_running_ahead and not pace.paused)


func open_button() -> Button:
	return _open


func speed_button(level: int) -> Button:
	return _buttons[level]


func _speed_button(text: String, action: Callable) -> Button:
	var button: Button = Ui.button(_speeds, text, &"ToolButton", action)
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(58.0, 52.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.expand_icon = true
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return button
