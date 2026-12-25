class_name ClockCase
extends HBoxContainer
## The time on flaps, how fast it runs, and the menu. At night the one big button that opens the
## airport is there instead.

const HEIGHT: float = 58.0
const FLAP: float = 38.0
const JAM: int = 22
const SPEED: Vector2 = Vector2(42.0, 42.0)

var _port: Port
var _day: Label
var _time: FlapText
var _speeds: PanelContainer
var _pause: Button
var _levels: Array[Button] = []
var _ahead: Button
var _night: PanelContainer
var _night_text: Label
var _open: Button
var _open_styles: Dictionary[String, StyleBox] = {}
var _day_case: PanelContainer
var _menu: Button
var _is_short: bool = false
## Over a board of the Model Room: one try after the other, and no days.
var _is_for_board: bool = false
var _minutes: int = -1
var _shown_day: int = -1


func set_up(port: Port) -> void:
	_port = port
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	_day_case = _case()
	var times: HBoxContainer = Ui.row(_day_case, 14)
	_day = Ui.label(times, "", &"CaseNote", false)
	_time = FlapText.create(5, FLAP)
	_time.is_clock = true
	times.add_child(_time)
	_build_speeds()
	_night = _case()
	_night_text = Ui.label(_night, "", &"CaseBody", false)
	_open = Ui.button(self, "NIGHT_OPEN", &"GoButton", port.stage.open_wanted.emit)
	_open.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed"]:
		_open_styles[state] = _open.get_theme_stylebox(state, &"GoButton")
	var mark: KeyMark = KeyMark.create(&"time_pause", false)
	_open.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	mark.grow_vertical = Control.GROW_DIRECTION_BOTH
	mark.offset_right = -16.0
	mark.minimum_size_changed.connect(_make_room_for.bind(mark))
	_make_room_for(mark)
	var menu_case: PanelContainer = _case()
	_menu = _button(menu_case, "menu", port.open.bind(&"pause"))
	_menu.tooltip_text = "ACTION_PAUSE"
	port.stage.changed.connect(_show_speed)
	_show_speed()
	advance()


## Only the pause and the speed that runs, where there is little room.
func set_short(is_short: bool) -> void:
	if is_short != _is_short:
		_is_short = is_short
		_show_speed()


## Once a frame. Writes only what is another thing.
func advance() -> void:
	var clock: ClockNow = _port.read.clock
	if clock.is_day != _day_case.visible or _shown_day != clock.day:
		_shown_day = clock.day
		_minutes = -1
		_day_case.visible = clock.is_day
		_speeds.visible = clock.is_day
		_night.visible = not clock.is_day and not _is_for_board
		_open.visible = not clock.is_day
		_day.text = tr("CLOCK_DAY").format({"day": clock.day})
		_night_text.text = tr("CLOCK_NIGHT").format({"day": clock.day})
	if clock.is_day and clock.minutes != _minutes:
		_minutes = clock.minutes
		_time.show_text(clock.text())


func open_button() -> Button:
	return _open


func menu_button() -> Button:
	return _menu


func pause_button() -> Button:
	return _pause


func ahead_button() -> Button:
	return _ahead


func speed_button(level: int) -> Button:
	return _levels[level]


func time_text() -> String:
	return _time.shown_text()


func flaps() -> FlapText:
	return _time


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _port != null:
		_shown_day = -1


func _build_speeds() -> void:
	_speeds = _case()
	var row: HBoxContainer = Ui.row(_speeds, 4)
	_pause = _button(row, "pause", _port.stage.pause_wanted.emit)
	_pause.tooltip_text = "ACTION_TIME_PAUSE"
	for level: int in Stage.SPEEDS.size():
		var button: Button = _button(row, "", _choose.bind(level))
		button.text = "%dx" % Stage.SPEEDS[level]
		_levels.append(button)
	# The sign for a jam lies beside the number, never higher than it.
	_levels[-1].add_theme_constant_override("icon_max_width", JAM)
	_levels[-1].tooltip_text = "CLOCK_FASTEST"
	_ahead = _button(row, "ahead", _port.stage.ahead_wanted.emit)
	_ahead.tooltip_text = "CLOCK_AHEAD"


func _choose(level: int) -> void:
	var stage: Stage = _port.stage
	if _is_short:
		# The one button there is goes through all of them.
		stage.speed_wanted.emit((stage.level + 1) % Stage.SPEEDS.size())
	else:
		stage.speed_wanted.emit(level)


func _show_speed() -> void:
	var stage: Stage = _port.stage
	_pause.set_pressed_no_signal(stage.is_paused)
	_ahead.set_pressed_no_signal(stage.is_running_ahead and not stage.is_paused)
	_ahead.visible = not _is_short
	var runs: bool = not stage.is_paused and not stage.is_running_ahead
	for level: int in _levels.size():
		_levels[level].visible = not _is_short or level == stage.level
		_levels[level].set_pressed_no_signal(runs and level == stage.level)
	# The highest speed waits while bags stand still. The button says how fast it really is.
	var speed: int = Stage.SPEEDS[-1]
	var is_held: bool = stage.is_stuck and stage.level == _levels.size() - 1
	_levels[-1].text = "%dx" % (Stage.WHEN_STUCK if is_held else speed)
	_levels[-1].icon = Ui.icon("jam") if is_held else null


func _case() -> PanelContainer:
	var case: PanelContainer = Ui.panel(self, &"CaseBar")
	case.custom_minimum_size.y = HEIGHT
	return case


func _button(parent: Node, icon: String, action: Callable) -> Button:
	var button: Button = Ui.button(parent, "", &"CaseButton", action)
	button.custom_minimum_size = SPEED
	button.toggle_mode = icon != "menu"
	button.focus_mode = Control.FOCUS_NONE
	if not icon.is_empty():
		button.icon = Ui.icon(icon)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return button


## The words of the button end before the key on it.
func _make_room_for(mark: KeyMark) -> void:
	var needed: float = mark.get_combined_minimum_size().x + 14.0
	for state: String in _open_styles:
		var style: StyleBox = _open_styles[state].duplicate()
		style.content_margin_right += needed
		_open.add_theme_stylebox_override(state, style)


## No day and no night: the button lets the board run.
func speak_of_boards() -> void:
	_is_for_board = true
	_open.text = "BOARD_RUN"
	_day.visible = false
	_shown_day = -1
