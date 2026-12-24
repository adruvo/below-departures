class_name PartCard
extends LooseSheet
## Something new to choose, on squared blue paper: what it is, what it does, what it costs.

signal wanted

const PICTURE: float = 230.0
const LOW_PICTURE: float = 150.0

var _button: Button
var _foot: HBoxContainer


static func create(picture: Texture2D, title: String, text: String, is_low: bool) -> PartCard:
	var card: PartCard = PartCard.new()
	card.page.add_child(BlueprintPicture.create(picture, LOW_PICTURE if is_low else PICTURE))
	var words: VBoxContainer = card.block(8, 16)
	(words.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	Ui.paragraph(words, title, &"PaperHeading", 160.0)
	Ui.paragraph(words, text, &"PaperBody", 160.0)
	card._foot = Ui.row(card.block(0, 16, 22), 12)
	return card


func button() -> Button:
	return _button


## A line more under the text, with a sign before it.
func add_note(text: String, icon: String, ink: Color) -> void:
	var words: Node = page.get_child(1).get_child(0)
	var row: HBoxContainer = Ui.row(words, 10)
	Ui.picture(row, Ui.icon(icon), 24.0).modulate = ink
	var note: Label = Ui.paragraph(row, text, &"PaperSmall", 140.0)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.add_theme_color_override("font_color", ink)
	note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


## What stands at the left end below: a price.
func show_price(text: String, is_bad: bool) -> void:
	var price: Label = Ui.label(_foot, text, &"PaperMoney", false)
	if is_bad:
		price.add_theme_color_override("font_color", Tokens.bad())


func show_button(text: String) -> void:
	_push()
	_button = Ui.button(_foot, text, &"GoButton", wanted.emit)
	lift_with(_button)


func show_stamp(text: String) -> void:
	_push()
	_foot.add_child(StampMark.create(text, Tokens.good(), 26))


func _push() -> void:
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foot.add_child(gap)
