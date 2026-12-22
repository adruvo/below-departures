class_name FlightRow
extends HBoxContainer
## One line of the departures board.

signal stand_pressed(flight: int, stand: int)

const TICKS: float = 20.0
const CLOSING_SECONDS: float = 15.0
const DESTINATION_CELLS: int = 14
const STATUS_CELLS: int = 9
const HEIGHT: float = 32.0

var flight: int

var _airport: Airport
var _stand: Button
var _time: Label
var _destination: FlapLabel
var _status: FlapLabel
var _count: Label
var _bar: ProgressBar
var _lost: Label
var _last: Dictionary = {}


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
	var open: float = Fields.number(state, "open") / TICKS
	_time.text = _airport.clock_text(open if phase in ["expected", "arrived"] else close)
	_stand.text = str(Fields.whole(state, "stand") + 1)
	_stand.disabled = not (phase == "expected" or phase == "arrived") or _airport.is_day()
	var left: float = close - _airport.now()
	_status.show_text(_status_text(phase, left))
	_status.color = _status_color(phase, left)
	var loaded: int = Fields.whole(state, "loaded")
	var planned: int = Fields.whole(state, "planned")
	_count.text = "%d/%d" % [loaded, planned]
	_bar.max_value = planned
	_bar.value = loaded
	var lost: int = Fields.whole(state, "lost")
	_lost.text = "-%d" % lost if lost > 0 else ""
	modulate.a = 0.5 if phase == "gone" else 1.0


## The short form leaves more of the airport free.
func set_short(short: bool) -> void:
	_destination.visible = not short


func stand_button() -> Button:
	return _stand


func _build() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time = Ui.label(self, "", &"MonoLabel", false)
	add_child(FlightPlate.create(_airport, flight))
	_destination = FlapLabel.create(DESTINATION_CELLS, HEIGHT)
	add_child(_destination)
	_destination.show_text(str(_airport.flight_defs[flight]["to"]))
	_stand = Ui.button(self, "", &"ToolButton", _on_stand)
	_stand.custom_minimum_size = Vector2(44.0, HEIGHT + 4.0)
	_stand.tooltip_text = "BOARD_STAND_TIP"
	_stand.focus_mode = Control.FOCUS_ALL
	_status = FlapLabel.create(STATUS_CELLS, HEIGHT)
	add_child(_status)
	var loads: VBoxContainer = Ui.column(self, 2)
	loads.custom_minimum_size.x = 92.0
	loads.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_count = Ui.label(loads, "", &"TinyLabel", false)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("background", _flat(Palette.OUTLINE))
	_bar.add_theme_stylebox_override("fill", _flat(_airport.flight_color(flight)))
	loads.add_child(_bar)
	_lost = Ui.label(self, "", &"PlateLabel", false)
	_lost.custom_minimum_size.x = 38.0
	_lost.add_theme_color_override("font_color", Palette.negative())


func _on_stand() -> void:
	stand_pressed.emit(flight, Fields.whole(_last, "stand"))


func _status_text(phase: String, left: float) -> String:
	if phase == "open" and left < CLOSING_SECONDS:
		return "%s %d" % [tr("FLIGHT_CLOSING"), ceili(left)]
	if phase == "expected" and _airport.is_day() and Fields.whole(_last, "checked_in") > 0:
		return tr("FLIGHT_CHECKIN")
	return tr("FLIGHT_" + phase.to_upper())


func _status_color(phase: String, left: float) -> Color:
	if phase == "open":
		return Palette.ACCENT if left < CLOSING_SECONDS else Palette.positive()
	return Palette.TEXT_DIM if phase in ["gone", "expected"] else Palette.TEXT


static func _flat(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style
