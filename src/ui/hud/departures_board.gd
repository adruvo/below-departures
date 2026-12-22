class_name DeparturesBoard
extends PanelContainer
## The flights of the day like on the wall of a terminal. At night it shows tomorrow, and the
## gate of a flight can be changed. Its head folds it away.

signal flapped
signal folded

const REFRESH_SECONDS: float = 0.2
const MOST_ROWS: int = 9

var _airport: Airport
var _rows: VBoxContainer
var _body: VBoxContainer
var _to_head: Label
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
	_rows = Ui.column(_body, 5)
	set_folded(false)
	rebuild()


func set_folded(is_away: bool) -> void:
	_body.visible = not is_away
	_fold.icon = Ui.icon("unfold" if is_away else "fold")
	folded.emit()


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
	_to_head.visible = not _airport.is_day()
	_trouble.show_trouble(_airport)
	_title.text = "BOARD_TODAY" if _airport.is_day() else "BOARD_TOMORROW"
	for state: Dictionary in _airport.sim.flights():
		var row: FlightRow = FlightRow.create(_airport, state)
		row.stand_pressed.connect(_on_stand_pressed)
		row.mark_moved(_airport.sim.trouble())
		_rows.add_child(row)
		row.set_short(_airport.is_day())
		for child: Node in row.find_children("*", "FlapLabel", true, false):
			var flaps: FlapLabel = child
			flaps.flapped.connect(flapped.emit)
	_limit()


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
		_trouble.show_trouble(_airport)
		if not is_folded():
			refresh()


func _build_columns() -> void:
	var names: HBoxContainer = Ui.row(_body, FlightRow.GAP)
	_column(names, "BOARD_TIME", FlightRow.TIME_WIDTH)
	_column(names, "BOARD_FLIGHT", FlightRow.PLATE_WIDTH)
	_to_head = _column(names, "BOARD_TO", FlightRow.TO_WIDTH)
	_column(names, "BOARD_GATE", FlightRow.STAND_WIDTH)
	_column(names, "BOARD_STATUS", 0.0)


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


## Tries the next gates until one is free at that time.
func _on_stand_pressed(flight: int, stand: int) -> void:
	for step: int in range(1, _airport.stand_count()):
		var next: int = (stand + step) % _airport.stand_count()
		var command: Dictionary = {"do": "move_flight", "flight": flight, "stand": next}
		if _airport.sim.check(command).is_empty():
			_airport.order(command)
			refresh()
			Audio.play_sfx(&"place")
			return
	Audio.play_ui(&"ui_error")
	Events.toast_requested.emit("ERROR_STAND_TAKEN")
