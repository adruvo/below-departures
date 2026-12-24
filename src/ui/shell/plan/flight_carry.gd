class_name FlightCarry
extends Control
## The plate of a flight that was pulled off tomorrow's list and hangs at the pointer, with the
## gate below it and whether it can go there.

const PLATE: Vector2 = Vector2(112.0, 44.0)
const OFFSET: Vector2 = Vector2(20.0, -58.0)
const FONT_SIZE: int = 26

var flight: FlightNow

var _port: Port
var _note: PanelContainer
var _gate: Label
var _words: Label
var _choice: GateChoice


func set_up(port: Port) -> void:
	_port = port
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = PLATE
	_note = Ui.panel(self, &"CaseTip")
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = Ui.row(_note, 10)
	_gate = Ui.label(row, "", &"CaseStrong", false)
	_words = Ui.label(row, "", &"CaseSmall", false)
	visible = false


func move_to(new_flight: FlightNow, at: Vector2) -> void:
	flight = new_flight
	visible = true
	_port.stage.carried_to.emit(flight.index, at)
	var room: Vector2 = get_viewport_rect().size
	global_position = (at + OFFSET).clamp(Vector2.ZERO, room - size)
	_choice = null
	var gate: int = _port.stage.gate_there
	_note.visible = gate >= 0
	if gate >= 0:
		_choice = _port.read.gates.choice(flight, gate)
		_gate.text = tr("GATE_NUMBER").format({"gate": gate + 1})
		_words.text = _choice.words
		var is_bad: bool = _choice.state > GateChoice.State.FREE
		_words.add_theme_color_override(
			"font_color", Tokens.bad_light() if is_bad else Tokens.good_light()
		)
		_note.reset_size()
		var right: float = room.x - global_position.x - _note.size.x
		_note.position = Vector2(minf(0.0, right), PLATE.y + 6.0)
	queue_redraw()


## Lets go of it. The gate it is meant for, -1 when there is none below it.
func let_go() -> int:
	visible = false
	_port.stage.put_down.emit()
	return _choice.gate if _choice != null else -1


func _draw() -> void:
	if flight == null:
		return
	var card: StyleBoxFlat = MaterialStyles.box(flight.color, Tokens.RADIUS_TAG)
	card.shadow_color = Tokens.SHADOW
	card.shadow_size = 8
	card.shadow_offset = Vector2(0.0, 5.0)
	draw_style_box(card, Rect2(Vector2.ZERO, PLATE))
	FlightBadge.draw_code(self, Rect2(Vector2.ZERO, PLATE), flight, FONT_SIZE, true)
