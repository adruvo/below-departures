class_name DeparturesBoard
extends PanelContainer
## The flights of the day like on the wall of a terminal. At night it shows tomorrow, and the
## gate of a flight can be changed.

signal flapped

const REFRESH_SECONDS: float = 0.2
const MOST_ROWS: int = 12

var _airport: Airport
var _rows: VBoxContainer
var _title: Label
var _until_refresh: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport
	theme_type_variation = &"BoardPanel"
	var column: VBoxContainer = Ui.column(self, 6)
	var head: HBoxContainer = Ui.row(column)
	_title = Ui.label(head, "BOARD_TODAY", &"SectionLabel")
	_rows = Ui.column(column, 5)
	rebuild()


## Lists the flights again: a new day, a new contract.
func rebuild() -> void:
	Ui.clear(_rows)
	_title.text = "BOARD_TODAY" if _airport.is_day() else "BOARD_TOMORROW"
	for state: Dictionary in _airport.sim.flights():
		var row: FlightRow = FlightRow.create(_airport, state)
		row.stand_pressed.connect(_on_stand_pressed)
		_rows.add_child(row)
		row.set_short(_airport.is_day())
		for child: Node in row.get_children():
			if child is FlapLabel:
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
		refresh()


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
