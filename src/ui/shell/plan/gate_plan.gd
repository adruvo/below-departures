class_name GatePlan
extends Page
## Tomorrow's gates on a time axis: a row for each gate, a block for each flight from the opening of
## its door until it closes. A block that is moved over another one is seen before it is let go.

const MARGIN: Vector2 = Vector2(90.0, 96.0)
const LEAST_MARGIN: Vector2 = Vector2(24.0, 40.0)
const SHADE: float = 0.4

var chart: GateChart

var _port: Port
var _board: Clipboard = Clipboard.new(10)
var _warning: HBoxContainer
var _why: Label
var _how: Label
var _scroll: ScrollContainer = ScrollContainer.new()
var _done: Button


static func create(port: Port) -> GatePlan:
	var page: GatePlan = GatePlan.new()
	page._port = port
	return page


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(Tokens.HINGE, SHADE)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	add_child(_board)
	_build_head()
	chart = GateChart.create(_port)
	chart.warned.connect(_warn)
	_board.page.add_child(chart.axis)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_board.page.add_child(_scroll)
	_scroll.add_child(chart)
	_scroll.resized.connect(func() -> void: chart.room = _scroll.size.y)
	_build_foot()
	resized.connect(_fit)
	_port.read.changed.connect(_on_changed)
	Events.input_device_changed.connect(func(_device: int) -> void: _show_how())
	_show_how()
	_warn("")
	_fit()
	Juice.fade_in(self, Tokens.CALM_TIME if Juice.reduced_motion else Tokens.PAPER_TIME)
	_focus_first.call_deferred()


func close() -> void:
	if not is_queued_for_deletion():
		UiOverlay.close(self)


func done_button() -> Button:
	return _done


func warning() -> String:
	return _why.text if _warning.modulate.a > 0.0 else ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"show_board"):
		get_viewport().set_input_as_handled()
		Audio.play(&"ui_back")
		close()


func _build_head() -> void:
	var head: HBoxContainer = Ui.row(_board.page, 20)
	var title: Label = Ui.label(head, "", &"PaperTitle", false)
	title.text = tr("GATE_PLAN_TITLE").format({"day": _port.read.clock.day})
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.custom_minimum_size.x = 200.0
	_warning = Ui.row(head, 10)
	Ui.picture(_warning, Ui.icon("warning"), 28.0)
	_why = Ui.label(_warning, "", &"PaperStrong", false)
	_why.add_theme_color_override("font_color", Tokens.bad())


func _build_foot() -> void:
	var foot: HBoxContainer = Ui.row(_board.page, 14)
	var unknown: Array[FlightNow] = _port.read.flights().filter(
		func(flight: FlightNow) -> bool: return flight.gate < 0
	)
	if not unknown.is_empty():
		var label: Label = Ui.label(foot, "GATE_PLAN_LATER", &"PaperStrong")
		label.tooltip_text = "BOARD_STAND_UNKNOWN"
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		var plates: PlateRow = PlateRow.create(unknown)
		foot.add_child(plates)
	_how = Ui.label(foot, "", &"PaperNote")
	_how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_how.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_how.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_how.custom_minimum_size.x = 180.0
	_done = Ui.button(foot, "GATE_PLAN_DONE", &"GoButton", close)


func _show_how() -> void:
	var is_pad: bool = InputHints.device == InputGlyphs.Device.GAMEPAD
	_how.text = "GATE_PLAN_HOW_PAD" if is_pad else "GATE_PLAN_HOW"


## The words why a flight cannot stand where it is held, "" when it can. Their place stays free,
## so that nothing moves when they come.
func _warn(why: String) -> void:
	_warning.modulate.a = 0.0 if why.is_empty() else 1.0
	if not why.is_empty():
		_why.text = why


func _on_changed(what: StringName) -> void:
	if what == AirportReader.FLIGHTS:
		chart.refresh()


func _fit() -> void:
	var margin: Vector2 = (size * Vector2(0.047, 0.088)).clamp(LEAST_MARGIN, MARGIN)
	_board.position = Vector2(margin.x, margin.y)
	_board.size = size - margin * 2.0


func _focus_first() -> void:
	if InputHints.device == InputGlyphs.Device.GAMEPAD and chart.focus_first():
		return
	UiOverlay.focus(_done)
