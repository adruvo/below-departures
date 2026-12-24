class_name WorkCard
extends Button
## One building work: its picture on squared blue paper, what it is for and what it costs. Large
## when several of them compete, a line of the list when not. A press chooses it.

const WIDTH: float = 372.0
const SHORT_WIDTH: float = 250.0
const PICTURE: float = 230.0
const LOW_PICTURE: float = 130.0
const LINE_PICTURE: Vector2 = Vector2(96.0, 76.0)

var work: WorkNow

var _margin: MarginContainer
var _width: float = 0.0
var _price: Container


static func large(new_work: WorkNow, is_short: bool) -> WorkCard:
	var card: WorkCard = _make(new_work, 0)
	card._width = SHORT_WIDTH if is_short else WIDTH
	card.custom_minimum_size.x = card._width
	var page: VBoxContainer = Ui.column(card._margin, 0)
	page.add_child(BlueprintPicture.create(new_work.picture, LOW_PICTURE if is_short else PICTURE))
	var around: MarginContainer = MarginContainer.new()
	around.mouse_filter = Control.MOUSE_FILTER_IGNORE
	around.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "bottom"]:
		around.add_theme_constant_override("margin_" + side, 18)
	around.add_theme_constant_override("margin_top", 12)
	page.add_child(around)
	var words: VBoxContainer = Ui.column(around, 6)
	card._say(words, new_work.title, &"PaperHeading")
	var story: Label = card._say(words, new_work.story, &"PaperSmall")
	story.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card._add_effect(words)
	card._add_airline(words)
	card._price = Ui.flow(words, 10)
	card._show_price()
	return card


static func line(new_work: WorkNow) -> WorkCard:
	var card: WorkCard = _make(new_work, 8)
	var row: HBoxContainer = Ui.row(card._margin, 14)
	var picture: TextureRect = Ui.picture(row, new_work.picture, LINE_PICTURE.y)
	picture.custom_minimum_size.x = LINE_PICTURE.x
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var words: VBoxContainer = Ui.column(row, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card._say(words, new_work.title, &"PaperStrong")
	card._add_airline(words)
	if not new_work.effect.is_empty():
		card._say(words, new_work.effect, &"PaperNote")
	card._price = Ui.row(row, 8)
	card._price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card._show_price()
	return card


static func _make(new_work: WorkNow, padding: int) -> WorkCard:
	var card: WorkCard = WorkCard.new()
	card.work = new_work
	card.theme_type_variation = &"ChoiceButton"
	card.toggle_mode = true
	card.set_meta(&"work", new_work.id)
	card.accessibility_name = new_work.title
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4 + padding)
	card.add_child(margin)
	card._margin = margin
	margin.minimum_size_changed.connect(card._grow)
	return card


func _grow() -> void:
	var least: Vector2 = _margin.get_combined_minimum_size()
	custom_minimum_size = Vector2(maxf(_width, least.x), least.y)


func _say(parent: Control, text: String, look: StringName) -> Label:
	var words: Label = Ui.paragraph(parent, text, look, 100.0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return words


func _add_effect(parent: Control) -> void:
	if work.effect.is_empty():
		return
	var row: HBoxContainer = Ui.row(parent, 8)
	Ui.picture(row, Ui.icon("check"), 22.0).modulate = Tokens.good()
	var words: Label = _say(row, work.effect, &"PaperSmall")
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_color_override("font_color", Tokens.good())


## Who will ask for a contract once it stands.
func _add_airline(parent: Control) -> void:
	if work.airline.is_empty() or work.is_built:
		return
	_say(parent, tr("WORKS_AIRLINE").format({"airline": work.airline}), &"PaperNote")


## The price with what is missing, or that it stands.
func _show_price() -> void:
	if work.is_built:
		_price.add_child(StampMark.create(tr("WORKS_STANDS"), Tokens.good(), 22))
		return
	if work.stamps > 0:
		Ui.label(_price, str(work.stamps), &"PaperNumber", false)
		Ui.picture(_price, Ui.icon("stamp"), 28.0)
	var price: Label = Ui.label(_price, Amounts.money(work.cost), &"PaperNumber", false)
	if work.short_of <= 0:
		return
	price.add_theme_color_override("font_color", Tokens.bad())
	var short: String = tr("WORKS_SHORT").format({"money": Amounts.money(work.short_of)})
	price.tooltip_text = short
	if _width > 0.0:
		var words: Label = Ui.label(_price, short, &"PaperNote", false)
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
