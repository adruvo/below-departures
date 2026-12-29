class_name PieceCard
extends PanelContainer
## One thing that may stand in front of the desks: what it does, what it costs, and a button that
## puts it up or away. What is there for one flight has a button for every flight instead.

## Wanted up, with a flight or without one, or away.
signal wanted(is_up: bool, flight: String)

const WIDTH: float = 262.0

var piece: PieceNow
var buttons: Array[Button] = []


static func create(new_piece: PieceNow, flights: Array[FlightNow], is_room: bool) -> PieceCard:
	var card: PieceCard = PieceCard.new()
	card.piece = new_piece
	card.theme_type_variation = &"PaperInset"
	card.custom_minimum_size.x = WIDTH
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card._build(flights, is_room)
	return card


func _build(flights: Array[FlightNow], is_room: bool) -> void:
	var column: VBoxContainer = Ui.column(self, 6)
	_say(column, piece.title, &"PaperStrong")
	_say(column, piece.job, &"PaperBody").size_flags_vertical = Control.SIZE_EXPAND_FILL
	_say(column, Amounts.money(piece.cost), &"PaperNumber")
	if piece.asks_for_flight():
		var row: HFlowContainer = Ui.flow(column, 6)
		for flight: FlightNow in flights:
			var is_mine: bool = piece.flight == str(flight.id)
			_add(row, str(flight.id), is_mine, wanted.emit.bind(not is_mine, str(flight.id)))
	else:
		var text: String = "PIECE_AWAY" if piece.is_up else "PIECE_UP"
		_add(column, text, piece.is_up, wanted.emit.bind(not piece.is_up, ""))
	for button: Button in buttons:
		button.disabled = not is_room and not piece.is_up


func _add(parent: Control, text: String, is_on: bool, action: Callable) -> void:
	var button: Button = Ui.button(parent, text, &"PlainButton", action)
	button.toggle_mode = true
	button.set_pressed_no_signal(is_on)
	buttons.append(button)


func _say(parent: Control, text: String, look: StringName) -> Label:
	var words: Label = Ui.paragraph(parent, text, look, WIDTH - 32.0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return words
