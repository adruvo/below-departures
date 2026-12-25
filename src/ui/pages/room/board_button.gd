class_name BoardButton
extends Button
## A thing on the table of the Model Room that can be chosen: its place in the picture, and a paper
## label with its name.

const LABEL: float = 46.0
## The sign of a solved board and the gap behind it.
const CHECK: float = 32.0
const FLAT_EDGE: float = 1.0

## Of the height of the place: where the middle of the label is.
var _label_at: float = 1.0
var _tag: PanelContainer
var _words: String
## What is left of them when the labels would lie over each other.
var _few_words: String
var _label: Label
var _is_done: bool = false
var _is_drawer: bool = false


## A board has its name below it.
static func of_board(card: BoardCard) -> BoardButton:
	var words: String = "%d  %s" % [card.number, card.title]
	var button: BoardButton = _create(words)
	button.name = "Board_" + card.id
	button._is_done = card.is_solved
	button._few_words = str(card.number)
	return button


## A drawer has it on its front.
static func of_drawer(words: String, few_words: String) -> BoardButton:
	var button: BoardButton = _create(words)
	button._few_words = few_words
	button._label_at = 0.46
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
	if _is_drawer:
		_make_flat()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = Ui.row(_tag, 8)
	if _is_done:
		Ui.picture(row, Ui.icon("check"), 24.0).modulate = Tokens.good()
	_label = Ui.label(row, _words, &"PaperStrong", false)


## The front of a drawer is lower than a slip of paper: its label has hardly any edge.
func _make_flat() -> void:
	var paper: StyleBox = _tag.get_theme_stylebox(&"panel").duplicate()
	paper.content_margin_top = FLAT_EDGE
	paper.content_margin_bottom = FLAT_EDGE
	_tag.add_theme_stylebox_override(&"panel", paper)


## So wide is the label with all its words.
func wanted_width() -> float:
	var font: Font = _label.get_theme_font(&"font")
	var letters: int = _label.get_theme_font_size(&"font_size")
	var words: float = font.get_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	return words + _tag.get_theme_stylebox(&"panel").get_minimum_size().x + CHECK * float(_is_done)


## With few words the slip says the rest about the one that is looked at.
func use_few_words(are_few: bool) -> void:
	var words: String = _few_words if are_few else _words
	if _label.text != words:
		_label.text = words
		size = Vector2.ZERO


func lie_at(place: Rect2) -> void:
	if position == place.position.round() and size == place.size.round():
		return
	position = place.position.round()
	size = place.size.round()
	_tag.reset_size()
	var middle: float = size.y * _label_at + (0.0 if _is_drawer else LABEL * 0.4)
	_tag.position = Vector2(size.x * 0.5, middle).round() - (_tag.size * 0.5).round()
