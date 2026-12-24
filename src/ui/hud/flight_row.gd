class_name FlightRow
extends HBoxContainer
## One line of the departures board: when the plane leaves, which flight, where, what happens.

signal stand_pressed(state: Dictionary)
signal flapped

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
var _color: Color
## What the line says, {} when all of it has to be written.
var _last: Dictionary = {}
var _is_moved: bool = false


static func create(airport: Airport, state: Dictionary) -> FlightRow:
	var row: FlightRow = FlightRow.new()
	row._airport = airport
	row.flight = Fields.whole(state, "id")
	row._build()
	row.refresh(state)
	return row


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_last = {}


## Asked for all lines several times a second, so it writes only what is new.
func refresh(state: Dictionary) -> void:
	var is_same: bool = state == _last
	# The seconds until a gate closes run without anything else that changes.
	if is_same and state["phase"] != "open":
		return
	_status.show_text(FlightStatus.text(_airport, state))
	_status.color = StatusInk.of(FlightStatus.tone(_airport, state))
	if is_same:
		return
	_last = state
	_time.text = _airport.clock_text(Fields.number(state, "close") / TICKS)
	_show_stand(state)
	_bar.max_value = Fields.whole(state, "planned")
	_bar.value = Fields.whole(state, "loaded")
	var lost: int = Fields.whole(state, "lost")
	_lost.text = "-%d" % lost if lost > 0 else ""
	modulate.a = 0.5 if state["phase"] == "gone" else 1.0


func _show_stand(state: Dictionary) -> void:
	var is_known: bool = Fields.flag(state, "is_known")
	var is_waiting: bool = state["phase"] == "expected" or state["phase"] == "arrived"
	_stand.text = str(Fields.whole(state, "stand") + 1) if is_known else _maybe(state)
	_stand.add_theme_color_override("font_color", Palette.TEXT if is_known else Palette.TEXT_DIM)
	_stand.disabled = not is_waiting or _airport.is_day() or _is_moved or not is_known
	if not is_known:
		_stand.tooltip_text = "BOARD_STAND_UNKNOWN"
	else:
		_stand.tooltip_text = "ERROR_GATE_FIXED" if _is_moved else "BOARD_STAND_TIP"


func _get_tooltip(_at_position: Vector2) -> String:
	return (
		tr("BOARD_ROW_TIP")
		. format(
			{
				"to": str(_airport.flight_defs[flight]["to"]),
				"hall": Halls.of_flight(_airport, flight),
				"loaded": Fields.whole(_last, "loaded"),
				"planned": Fields.whole(_last, "planned"),
			}
		)
	)


## A hand that builds has to know only from which hall to which gate. The wide form says everything.
func set_form(form: DeparturesBoard.Form) -> void:
	var is_wide: bool = form == DeparturesBoard.Form.WIDE
	_destination.visible = is_wide
	_time.visible = form != DeparturesBoard.Form.HAND
	for control: Control in [_progress, _lost]:
		control.visible = is_wide or form == DeparturesBoard.Form.DAY


## A gate that the airport gave away for tomorrow stands out and cannot be changed.
func mark_moved(changes: Array[Dictionary]) -> void:
	_is_moved = changes.any(
		func(change: Dictionary) -> bool: return Fields.whole(change, "flight") == flight
	)
	# Whether a gate can be changed hangs on the hour as well, not only on what the flight does.
	_last = {}
	if _is_moved:
		_stand.add_theme_color_override("font_disabled_color", Palette.TEXT)
	else:
		_stand.remove_theme_color_override("font_disabled_color")


## The player may have chosen other colors since the line was built.
func is_in_its_color() -> bool:
	return _color == _airport.flight_color(flight)


func stand_button() -> Button:
	return _stand


func status_text() -> String:
	return _status.shown_text()


func _build() -> void:
	_color = _airport.flight_color(flight)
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
	_stand.focus_mode = Control.FOCUS_ALL
	_progress = Ui.column(self, 3)
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status = FlapLabel.create(STATUS_CELLS, HEIGHT)
	_status.flapped.connect(flapped.emit)
	_progress.add_child(_status)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 5.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("background", _flat(Palette.OUTLINE))
	_bar.add_theme_stylebox_override("fill", _flat(_color))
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
