class_name DeparturesBoard
extends PanelContainer
## The flights of the day like on the wall of a terminal. At night it shows tomorrow, and the
## gate of a flight can be changed. Its head folds it away. With a part in the hand it is narrow.

signal flapped
signal folded
## The player wants another gate for a flight, or points at one. -1 when nobody is pointed at.
signal gate_wanted(state: Dictionary)
signal flight_pointed(flight: int)

const REFRESH_SECONDS: float = 0.2
const MOST_ROWS: int = 9
## A list that is longer than the room for it can be scrolled, but this much is always there.
const LEAST_LIST: float = 180.0

## How high the board may get.
var room: float = 1080.0:
	set(value):
		room = value
		_fit.call_deferred()

var _airport: Airport
var _rows: VBoxContainer
var _body: VBoxContainer
var _scroll: ScrollContainer = ScrollContainer.new()
var _is_narrow: bool = false
var _to_head: Label
## Heads of the columns that the narrow form leaves out.
var _wide_heads: Array[Label] = []
var _title: Label
var _fold: Button
var _trouble: TroubleLine = TroubleLine.new()
var _until_refresh: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport
	theme_type_variation = &"BoardPanel"
	var column: VBoxContainer = Ui.column(self, 6)
	var head: HBoxContainer = Ui.row(column)
	_title = Ui.label(head, "BOARD_TODAY", &"SectionLabel")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fold = Ui.button(head, "", &"ToolButton", func() -> void: set_folded(not is_folded()))
	_fold.focus_mode = Control.FOCUS_NONE
	_fold.expand_icon = true
	_fold.custom_minimum_size = Vector2(40.0, 40.0)
	column.add_child(_trouble)
	_body = Ui.column(column, 6)
	_build_columns()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(_scroll)
	_rows = Ui.column(_scroll, 5)
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.minimum_size_changed.connect(_fit.call_deferred)
	set_folded(false)
	rebuild()


func set_folded(is_away: bool) -> void:
	_body.visible = not is_away
	_fold.icon = Ui.icon("unfold" if is_away else "fold")
	folded.emit()


## Only flight, hall and gate, so that the hall below can be seen while somebody builds.
func set_narrow(narrow: bool) -> void:
	if narrow == _is_narrow:
		return
	_is_narrow = narrow
	_show_form()


func is_folded() -> bool:
	return not _body.visible


## The button with the gate of a flight.
func stand_button(flight: int) -> Button:
	for row: FlightRow in _rows.get_children():
		if row.flight == flight:
			return row.stand_button()
	return null


func fold_button() -> Button:
	return _fold


func trouble_line() -> TroubleLine:
	return _trouble


## Lists the flights again: a new day, a new contract.
func rebuild() -> void:
	Ui.clear(_rows)
	_title.text = "BOARD_TODAY" if _airport.is_day() else "BOARD_TOMORROW"
	for state: Dictionary in _airport.sim.flights():
		var row: FlightRow = FlightRow.create(_airport, state)
		row.stand_pressed.connect(gate_wanted.emit)
		row.mouse_entered.connect(flight_pointed.emit.bind(row.flight))
		row.mouse_exited.connect(flight_pointed.emit.bind(-1))
		row.mark_moved(_airport.sim.trouble())
		_rows.add_child(row)
		for child: Node in row.find_children("*", "FlapLabel", true, false):
			var flaps: FlapLabel = child
			flaps.flapped.connect(flapped.emit)
	_limit()
	_show_form()


func _show_form() -> void:
	var is_short: bool = _airport.is_day()
	_to_head.visible = not is_short and not _is_narrow
	for head: Label in _wide_heads:
		head.visible = not _is_narrow
	for row: FlightRow in _rows.get_children():
		row.set_form(is_short, _is_narrow)
	_show_trouble()
	reset_size()


func _show_trouble() -> void:
	_trouble.show_trouble(_airport)
	_trouble.visible = _trouble.visible and not _is_narrow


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
	for state: Dictionary in _airport.sim.flights():
		for row: FlightRow in _rows.get_children():
			if row.flight == Fields.whole(state, "id"):
				row.refresh(state)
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
	if _until_refresh <= 0.0 and is_visible_in_tree():
		_until_refresh = REFRESH_SECONDS
		_show_trouble()
		if not is_folded():
			refresh()


func _build_columns() -> void:
	var names: HBoxContainer = Ui.row(_body, FlightRow.GAP)
	_wide_heads = [
		_column(names, "BOARD_TIME", FlightRow.TIME_WIDTH),
	]
	_column(names, "BOARD_FLIGHT", FlightRow.PLATE_WIDTH)
	_to_head = _column(names, "BOARD_TO", FlightRow.TO_WIDTH)
	_column(names, "BOARD_HALL", FlightRow.HALL_WIDTH)
	_column(names, "BOARD_GATE", FlightRow.STAND_WIDTH)
	_wide_heads.append(_column(names, "BOARD_STATUS", 0.0))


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
