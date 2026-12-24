class_name FlightRow
extends HBoxContainer
## One line of the departures board: when the plane leaves, which flight, where, what happens.

signal stand_pressed(state: Dictionary)

const TICKS: float = 20.0
const STATUS_CELLS: int = 10
const HEIGHT: float = 28.0
const GAP: int = 8
## Widths of the columns, the head of the board uses them too.
const TIME_WIDTH: float = 80.0
const TO_WIDTH: float = 208.0
const PLATE_WIDTH: float = 92.0
const HALL_WIDTH: float = 74.0
const STAND_WIDTH: float = 92.0
const LOST_WIDTH: float = 40.0

var flight: int

var _airport: Airport
var _stand: Button
var _time: Label
var _destination: Label
var _status: FlapLabel
var _bar: ProgressBar
var _progress: VBoxContainer
var _lost: Label
var _last: Dictionary = {}
var _is_moved: bool = false


static func create(airport: Airport, state: Dictionary) -> FlightRow:
	var row: FlightRow = FlightRow.new()
	row._airport = airport
	row.flight = Fields.whole(state, "id")
	row._build()
	row.refresh(state)
	return row


func refresh(state: Dictionary) -> void:
	_last = state
	var phase: String = state["phase"]
	var close: float = Fields.number(state, "close") / TICKS
	_time.text = _airport.clock_text(close)
	var is_known: bool = Fields.flag(state, "is_known")
	_stand.text = str(Fields.whole(state, "stand") + 1) if is_known else _maybe(state)
	_stand.add_theme_color_override("font_color", Palette.TEXT if is_known else Palette.TEXT_DIM)
	var is_waiting: bool = phase == "expected" or phase == "arrived"
	_stand.disabled = not is_waiting or _airport.is_day() or _is_moved or not is_known
	if not is_known:
		_stand.tooltip_text = "BOARD_STAND_UNKNOWN"
	elif not _is_moved:
		_stand.tooltip_text = "BOARD_STAND_TIP"
	_status.show_text(FlightStatus.text(_airport, state))
	_status.color = FlightStatus.color(_airport, state)
	var loaded: int = Fields.whole(state, "loaded")
	var planned: int = Fields.whole(state, "planned")
	_bar.max_value = planned
	_bar.value = loaded
	var lost: int = Fields.whole(state, "lost")
	_lost.text = "-%d" % lost if lost > 0 else ""
	tooltip_text = tr("BOARD_ROW_TIP").format(
		{
			"to": str(_airport.flight_defs[flight]["to"]),
			"hall": Halls.of_flight(_airport, flight),
			"loaded": loaded,
			"planned": planned
		}
	)
	modulate.a = 0.5 if phase == "gone" else 1.0


## A hand that builds has to know only from which hall to which gate. The wide form says everything.
func set_form(form: DeparturesBoard.Form) -> void:
	var is_wide: bool = form == DeparturesBoard.Form.WIDE
	_destination.visible = is_wide
	_time.visible = form != DeparturesBoard.Form.HAND
	for control: Control in [_progress, _lost]:
		control.visible = is_wide or form == DeparturesBoard.Form.DAY


## A gate that the airport gave away for tomorrow stands out and cannot be changed.
func mark_moved(trouble: Dictionary) -> void:
	_is_moved = trouble.get("what") == "gate_change" and Fields.whole(trouble, "flight") == flight
	if _is_moved:
		_stand.disabled = true
		_stand.tooltip_text = "ERROR_GATE_FIXED"
		_stand.add_theme_color_override("font_disabled_color", Palette.TEXT)


func stand_button() -> Button:
	return _stand


func status_text() -> String:
	return _status.shown_text()


func _build() -> void:
	add_theme_constant_override("separation", GAP)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_time = Ui.label(self, "", &"MonoLabel", false)
	_time.custom_minimum_size.x = TIME_WIDTH
	var plate: FlightPlate = FlightPlate.create(_airport, flight)
	plate.custom_minimum_size.x = PLATE_WIDTH
	add_child(plate)
	_destination = Ui.label(self, str(_airport.flight_defs[flight]["to"]), &"BodyLabel", false)
	_destination.custom_minimum_size.x = TO_WIDTH
	_destination.clip_text = true
	_destination.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var hall: Label = Ui.label(self, Halls.of_flight(_airport, flight, true), &"MonoLabel", false)
	hall.custom_minimum_size.x = HALL_WIDTH
	hall.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stand = Ui.button(self, "", &"ToolButton", _on_stand)
	_stand.custom_minimum_size = Vector2(STAND_WIDTH, HEIGHT + 4.0)
	_stand.tooltip_text = "BOARD_STAND_TIP"
	_stand.focus_mode = Control.FOCUS_ALL
	_progress = Ui.column(self, 3)
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status = FlapLabel.create(STATUS_CELLS, HEIGHT)
	_progress.add_child(_status)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 5.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("background", _flat(Palette.OUTLINE))
	_bar.add_theme_stylebox_override("fill", _flat(_airport.flight_color(flight)))
	_progress.add_child(_bar)
	_lost = Ui.label(self, "", &"PlateLabel", false)
	_lost.custom_minimum_size.x = LOST_WIDTH
	_lost.add_theme_color_override("font_color", Palette.negative())


func _on_stand() -> void:
	stand_pressed.emit(_last)


## The gates one of which the tower will name: "4-6".
static func _maybe(state: Dictionary) -> String:
	var gates: Array = Fields.list(state, "maybe")
	if gates.is_empty():
		return "?"
	var first: int = gates[0]
	var last: int = gates[-1]
	return "%d-%d" % [first + 1, last + 1] if last > first else str(first + 1)


static func _flat(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style
