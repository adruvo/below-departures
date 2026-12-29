class_name GateChooser
extends PanelContainer
## The gates a flight of tomorrow can leave from, on a slip beside its line, or the carousels of one
## that comes home. What cannot be picked is there too and says why.

signal chosen(flight: FlightNow, gate: int)

const WIDTH: float = 330.0
const GAP: int = 18
const NUMBER: float = 40.0
## Airports with many gates show them in two columns.
const MOST_ROWS: int = 10
const FADED: float = 0.62

## The flight it is open for, null while it is closed.
var flight: FlightNow

var _port: Port
var _title: Label
var _gates: GridContainer
var _buttons: Dictionary[int, Button] = {}


func set_up(port: Port) -> void:
	_port = port
	theme_type_variation = &"PaperPanel"
	var column: VBoxContainer = Ui.column(self, 8)
	_title = Ui.label(column, "", &"PaperLead", false)
	_gates = GridContainer.new()
	_gates.add_theme_constant_override("h_separation", GAP)
	_gates.add_theme_constant_override("v_separation", 0)
	column.add_child(_gates)
	visible = false


## Opens for a flight, or closes when it is open for that one already.
func toggle(wanted: FlightNow) -> void:
	if visible and flight == wanted:
		close()
		return
	flight = wanted
	_title.text = tr("GATE_LIST_TITLE").format({"flight": flight.id})
	Ui.clear(_gates)
	_buttons.clear()
	for choice: GateChoice in _port.read.gates.choices(flight):
		if (choice.gate >= flight.first_family) == flight.is_homeward():
			_add(choice)
	_gates.columns = 1 if _buttons.size() <= MOST_ROWS else 2
	visible = true
	reset_size()
	if InputHints.device == InputGlyphs.Device.GAMEPAD:
		_focus_first()


## No wider than `room`: beside a long board the words of two columns get shorter.
func fit(room: float) -> void:
	var edge: float = get_theme_stylebox(&"panel").get_minimum_size().x
	var most: float = (room - edge - GAP * (_gates.columns - 1)) / _gates.columns
	var width: float = floorf(minf(WIDTH, most))
	for button: Button in _buttons.values():
		button.custom_minimum_size.x = width
	size.x = 0.0


func close() -> void:
	flight = null
	visible = false


func gate_button(gate: int) -> Button:
	return _buttons[gate]


## Before the keys of the game, which would open the menu.
func _shortcut_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel") and not UiOverlay.covers(self):
		get_viewport().set_input_as_handled()
		close()


func _add(choice: GateChoice) -> void:
	var is_mine: bool = choice.state == GateChoice.State.MINE
	var button: Button = Ui.button(_gates, "", &"RowButton", _choose.bind(choice.gate))
	_buttons[choice.gate] = button
	button.custom_minimum_size = Vector2(WIDTH, Tokens.TARGET)
	button.disabled = not is_mine and not choice.can_be_taken()
	var row: HBoxContainer = Ui.row(button, 8)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var number: Label = Ui.label(row, _port.read.gates.name_of(choice.gate), &"PaperNumber", false)
	number.custom_minimum_size.x = NUMBER
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var words: Label = Ui.label(row, choice.words, &"PaperSmall", false)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.clip_text = true
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.accessibility_name = "%s, %s" % [_port.read.gates.name_of(choice.gate), choice.words]
	if is_mine:
		number.add_theme_stylebox_override("normal", MaterialStyles.box(Tokens.GO, 6))
	elif choice.can_be_taken():
		Ui.picture(row, Ui.icon("check"), 22.0).modulate = Tokens.good()
	row.modulate.a = FADED if button.disabled else 1.0


func _choose(gate: int) -> void:
	var wanted: FlightNow = flight
	close()
	if wanted.gate != gate:
		chosen.emit(wanted, gate)


func _focus_first() -> void:
	for button: Button in _buttons.values():
		if not button.disabled:
			UiOverlay.focus(button)
			return
