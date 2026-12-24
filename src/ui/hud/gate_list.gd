class_name GateList
extends PanelContainer
## The gates a flight can leave from tomorrow. What cannot be picked is there too and says why.

signal chosen(flight: int, stand: int)

const WIDTH: float = 330.0
const ROW: float = 44.0
const NUMBER: float = 34.0
## Airports with many gates show them in two columns.
const MOST_ROWS: int = 10
const REASONS: Dictionary[String, String] = {
	"no_ground": "GATE_NO_LAND", "nothing_there": "GATE_NOT_BUILT", "not_now": "ERROR_NOT_NOW"
}

## The flight it is open for, -1 while it is closed.
var flight: int = -1

var _airport: Airport
var _title: Label
var _gates: GridContainer


func set_up(airport: Airport) -> void:
	_airport = airport
	theme_type_variation = &"BoardPanel"
	var column: VBoxContainer = Ui.column(self, 8)
	_title = Ui.label(column, "", &"SectionLabel", false)
	_gates = GridContainer.new()
	column.add_child(_gates)
	visible = false


## Opens for a flight, or closes when it is open for that one already.
func toggle(state: Dictionary) -> void:
	var wanted: int = Fields.whole(state, "id")
	if visible and flight == wanted:
		close()
		return
	flight = wanted
	_title.text = tr("GATE_LIST_TITLE").format(
		{"flight": str(_airport.flight_defs[flight]["code"])}
	)
	Ui.clear(_gates)
	_gates.columns = 1 if _airport.stand_count() <= MOST_ROWS else 2
	for stand: int in _airport.stand_count():
		_add_gate(stand, Fields.whole(state, "stand") == stand)
	visible = true
	if InputHints.device == InputGlyphs.Device.GAMEPAD:
		_focus_first()


func close() -> void:
	flight = -1
	visible = false


func gate_button(stand: int) -> Button:
	var button: Button = _gates.get_child(stand)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _add_gate(stand: int, is_mine: bool) -> void:
	var button: Button = Ui.button(_gates, "", &"ChipButton", _choose.bind(stand))
	button.custom_minimum_size = Vector2(WIDTH, ROW)
	button.toggle_mode = true
	button.set_pressed_no_signal(is_mine)
	var command: Dictionary = {"do": "move_flight", "flight": flight, "stand": stand}
	var problem: String = "" if is_mine else _airport.sim.check(command)
	button.disabled = not problem.is_empty()
	var row: HBoxContainer = Ui.row(button, 12)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	var number: Label = Ui.label(row, str(stand + 1), &"MonoLabel", false)
	number.custom_minimum_size.x = NUMBER
	var text: String = tr("GATE_NOW") if is_mine else _reason(problem, stand)
	var words: Label = Ui.label(row, text, &"TinyLabel", false)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.clip_text = true
	row.modulate.a = 0.55 if button.disabled else 1.0
	if is_mine:
		for label: Label in [number, words]:
			label.add_theme_color_override("font_color", Palette.ACCENT_TEXT)


func _reason(problem: String, stand: int) -> String:
	if problem.is_empty():
		return tr("GATE_FREE")
	if problem != "stand_taken":
		return tr(REASONS[problem] if REASONS.has(problem) else "ERROR_" + problem.to_upper())
	var mine: Dictionary = {}
	for state: Dictionary in _airport.sim.flights():
		if Fields.whole(state, "id") == flight:
			mine = state
	for state: Dictionary in _airport.sim.flights():
		var is_there: bool = Fields.whole(state, "stand") == stand
		if is_there and _overlap(state, mine):
			return (
				tr("GATE_TAKEN" if Fields.flag(state, "is_known") else "GATE_KEPT")
				. format(
					{
						"flight": str(_airport.flight_defs[Fields.whole(state, "id")]["code"]),
						"from": _clock(state, "open"),
						"to": _clock(state, "close"),
					}
				)
			)
	return tr("ERROR_STAND_TAKEN")


func _clock(state: Dictionary, moment: String) -> String:
	return _airport.clock_text(Fields.number(state, moment) / Airport.TICKS_PER_SECOND)


func _choose(stand: int) -> void:
	var wanted: int = flight
	close()
	chosen.emit(wanted, stand)


func _focus_first() -> void:
	for button: Button in _gates.get_children():
		if not button.disabled:
			UiOverlay.focus(button)
			return


static func _overlap(one: Dictionary, other: Dictionary) -> bool:
	return (
		Fields.whole(one, "open") < Fields.whole(other, "close")
		and Fields.whole(other, "open") < Fields.whole(one, "close")
	)
