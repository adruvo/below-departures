class_name BoardButton
extends Button
## A thing on the table of the Model Room that can be chosen: its place in the picture, and a paper
## label with its name.

const LABEL: float = 46.0

## Of the height of the place: where the middle of the label is.
var _label_at: float = 1.0
var _tag: PanelContainer
var _words: String
var _is_done: bool = false
var _is_drawer: bool = false


## A board has its name below it.
static func of_board(card: BoardCard) -> BoardButton:
	var words: String = "%d  %s" % [card.number, card.title]
	var button: BoardButton = _create(words + (" ?" if card.was_told else ""))
	button.name = "Board_" + card.id
	button._is_done = card.is_solved
	return button


## A drawer has it on its front.
static func of_drawer(words: String) -> BoardButton:
	var button: BoardButton = _create(words)
	button._label_at = 0.42
	button._is_drawer = true
	return button


static func _create(words: String) -> BoardButton:
	var button: BoardButton = BoardButton.new()
	button._words = words
	button.accessibility_name = words
	button.theme_type_variation = &"TagButton"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return button


func _ready() -> void:
	_tag = Ui.panel(self, &"PaperSlip")
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = Ui.row(_tag, 8)
	if _is_done:
		Ui.picture(row, Ui.icon("check"), 24.0).modulate = Tokens.good()
	Ui.label(row, _words, &"PaperStrong", false)


## An open drawer comes forward: its label moves up, off the one below it.
func set_open(is_open: bool) -> void:
	_label_at = 0.12 if is_open else 0.42
	size = Vector2.ZERO


func lie_at(place: Rect2) -> void:
	if position == place.position.round() and size == place.size.round():
		return
	position = place.position.round()
	size = place.size.round()
	_tag.reset_size()
	var middle: float = size.y * _label_at + (0.0 if _is_drawer else LABEL * 0.4)
	_tag.position = Vector2(size.x * 0.5, middle).round() - (_tag.size * 0.5).round()
