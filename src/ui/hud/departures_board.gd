class_name DeparturesBoard
extends PanelContainer
## The flights of the day like on the wall of a terminal. At night it shows tomorrow, and the
## gate of a flight can be changed. Its head folds it away or makes it wide, and it stays like that
## on the next nights. With a part in the hand it is as narrow as can be.

signal flapped
signal folded
## The player wants another gate for a flight, or points at one. -1 when nobody is pointed at.
signal gate_wanted(state: Dictionary)
signal flight_pointed(flight: int)

## What a line says: hall and gate for a hand that builds, the time as well at night, how the
## loading goes by day, and everything.
enum Form { HAND, NIGHT, DAY, WIDE }

const REFRESH_SECONDS: float = 0.2
const MOST_ROWS: int = 9
## So many lines are brought up to date in one frame. At the start of a day all of them change.
const LINES_AT_ONCE: int = 6
## A list that is longer than the room for it can be scrolled, but this much is always there.
const LEAST_LIST: float = 180.0

## How high the board may get.
var room: float = 1080.0:
	set(value):
		room = value
		_fit.call_deferred()

var _airport: Airport
var _rows: VBoxContainer
## The line of every flight that is listed.
var _lines: Dictionary[int, FlightRow] = {}
var _body: VBoxContainer
var _scroll: ScrollContainer = ScrollContainer.new()
var _is_building: bool = false
var _time_head: Label
var _to_head: Label
var _status_head: Label
var _widen: Button
var _title: Label
var _fold: Button
var _trouble: TroubleList = TroubleList.new()
var _until_refresh: float = 0.0
## The flights whose lines are still to be brought up to date.
var _news: Array = []


func set_up(airport: Airport) -> void:
	_airport = airport
	theme_type_variation = &"BoardPanel"
	var column: VBoxContainer = Ui.column(self, 6)
	var head: HBoxContainer = Ui.row(column)
	_title = Ui.label(head, "BOARD_TODAY", &"SectionLabel")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_widen = _head_button(head, _on_widen)
	_widen.icon = Ui.icon("wide")
	_widen.toggle_mode = true
	_widen.tooltip_text = "BOARD_WIDE"
	_fold = _head_button(head, _on_fold)
	column.add_child(_trouble)
	_body = Ui.column(column, 6)
	_build_columns()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(_scroll)
	_rows = Ui.column(_scroll, 5)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.minimum_size_changed.connect(_fit.call_deferred)
	set_folded(Settings.data.board_folded)
	rebuild()


static func _head_button(head: Control, action: Callable) -> Button:
	var button: Button = Ui.button(head, "", &"ToolButton", action)
	button.focus_mode = Control.FOCUS_NONE
	button.expand_icon = true
	button.custom_minimum_size = Vector2(40.0, 40.0)
	return button


func _on_fold() -> void:
	set_folded(not is_folded())
	Settings.set_board(is_folded(), Settings.data.board_wide)


func _on_widen() -> void:
	Settings.set_board(is_folded(), not Settings.data.board_wide)
	_show_form()


func set_folded(is_away: bool) -> void:
	_body.visible = not is_away
	_fold.icon = Ui.icon("unfold" if is_away else "fold")
	_widen.visible = not is_away
	folded.emit()


## Only flight, hall and gate, so that the hall below can be seen while somebody builds.
func set_building(is_building: bool) -> void:
	if is_building == _is_building:
		return
	_is_building = is_building
	_show_form()


func form() -> Form:
	if _is_building:
		return Form.HAND
	if Settings.data.board_wide:
		return Form.WIDE
	return Form.DAY if _airport.is_day() else Form.NIGHT


func is_folded() -> bool:
	return not _body.visible


## The button with the gate of a flight.
func stand_button(flight: int) -> Button:
	return _lines[flight].stand_button() if _lines.has(flight) else null


func fold_button() -> Button:
	return _fold


func trouble_list() -> TroubleList:
	return _trouble


## Lists the flights again: a new day, a new contract. Only a flight without a line gets a new one.
func rebuild() -> void:
	_title.text = "BOARD_TODAY" if _airport.is_day() else "BOARD_TOMORROW"
	_news.clear()
	var moved: Array[Dictionary] = Incidents.effects(_airport, "other_gate")
	var gone: Dictionary[int, FlightRow] = _lines.duplicate()
	var place: int = 0
	for state: Dictionary in _airport.flights():
		var flight: int = Fields.whole(state, "id")
		if not _lines.has(flight) or not _lines[flight].is_in_its_color():
			_lines[flight] = _add_line(state)
		else:
			gone.erase(flight)
		_lines[flight].mark_moved(moved)
		_lines[flight].refresh(state)
		# Every move lays out the whole board again, and hardly any line has another place.
		if _lines[flight].get_index() != place:
			_rows.move_child(_lines[flight], place)
		place += 1
	for flight: int in gone:
		if _lines[flight] == gone[flight]:
			_lines.erase(flight)
		_rows.remove_child(gone[flight])
		gone[flight].queue_free()
	_limit()
	_show_form()


func _add_line(state: Dictionary) -> FlightRow:
	var row: FlightRow = FlightRow.create(_airport, state)
	row.stand_pressed.connect(gate_wanted.emit)
	row.mouse_entered.connect(flight_pointed.emit.bind(row.flight))
	row.mouse_exited.connect(flight_pointed.emit.bind(-1))
	row.flapped.connect(flapped.emit)
	_rows.add_child(row)
	return row


func _show_form() -> void:
	var now: Form = form()
	_time_head.visible = now != Form.HAND
	_to_head.visible = now == Form.WIDE
	_status_head.visible = now == Form.WIDE or now == Form.DAY
	_widen.set_pressed_no_signal(Settings.data.board_wide)
	for row: FlightRow in _rows.get_children():
		row.set_form(now)
	_show_trouble()
	reset_size()


func _show_trouble() -> void:
	_trouble.refresh(_airport)
	_trouble.visible = _trouble.visible and not _is_building


## As high as its lines, or as high as there is room.
func _fit() -> void:
	if not is_inside_tree():
		return
	var around: float = get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	var wanted: float = _rows.get_combined_minimum_size().y
	var height: float = minf(wanted, maxf(room - around, LEAST_LIST))
	_scroll.custom_minimum_size.y = height
	var bar: float = _scroll.get_v_scroll_bar().size.x if height < wanted else 0.0
	_scroll.custom_minimum_size.x = _rows.get_combined_minimum_size().x + bar


func refresh() -> void:
	_news = _airport.flights().duplicate()
	_show_news(_news.size())


func _show_news(most: int) -> void:
	for line: int in mini(most, _news.size()):
		var state: Dictionary = _news.pop_back()
		var row: FlightRow = _lines.get(Fields.whole(state, "id"))
		if row != null:
			row.refresh(state)
	if _news.is_empty():
		_limit()


## Puts the focus on the first gate that can be changed. For keyboard and pad.
func focus_first() -> bool:
	for row: FlightRow in _rows.get_children():
		if row.visible and not row.stand_button().disabled:
			UiOverlay.focus(row.stand_button())
			return true
	return false


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not _news.is_empty():
		_show_news(LINES_AT_ONCE)
	elif _until_refresh <= 0.0 and is_visible_in_tree():
		_until_refresh = REFRESH_SECONDS
		_show_trouble()
		if not is_folded():
			_news = _airport.flights().duplicate()


func _build_columns() -> void:
	var names: HBoxContainer = Ui.row(_body, FlightRow.GAP)
	_time_head = _column(names, "BOARD_TIME", FlightRow.TIME_WIDTH)
	_column(names, "BOARD_FLIGHT", FlightRow.PLATE_WIDTH)
	_to_head = _column(names, "BOARD_TO", FlightRow.TO_WIDTH)
	_column(names, "BOARD_HALL", FlightRow.HALL_WIDTH)
	_column(names, "BOARD_GATE", FlightRow.STAND_WIDTH)
	_status_head = _column(names, "BOARD_STATUS", 0.0)


func _column(parent: Control, text: String, width: float) -> Label:
	var label: Label = Ui.label(parent, text, &"TinyLabel")
	label.custom_minimum_size.x = width
	label.clip_text = width > 0.0
	return label


## Long days hide the flights that are gone.
func _limit() -> void:
	var over: int = _rows.get_child_count() - MOST_ROWS
	for row: FlightRow in _rows.get_children():
		row.visible = over <= 0 or row.modulate.a > 0.9
		if not row.visible:
			over -= 1
