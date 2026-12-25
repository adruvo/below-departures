class_name BoardingPass
extends Button
## An airport of the career on a boarding card: its picture, what is special about it, the day it
## stands at, and on the stub its number and the medals.

const HEIGHT: float = 188.0
const LOW_HEIGHT: float = 146.0
const PICTURE_WIDTH: float = 300.0
const LOW_PICTURE_WIDTH: float = 156.0
const STUB_WIDTH: float = 148.0
const LOW_STUB_WIDTH: float = 116.0
const EDGE: float = 5.0
const DASH: float = 9.0
## A locked airport is a promise, not a secret: its picture is there, in grey.
const LOCKED: Color = Color(0.78, 0.78, 0.8)

var id: String

var _stub: float


## `is_won`: its door has opened a moment ago, and the save does not know yet.
static func create(airport: String, is_low: bool, is_won: bool = false) -> BoardingPass:
	var card: BoardingPass = BoardingPass.new()
	card.id = airport
	card.theme_type_variation = &"PassButton"
	card.toggle_mode = true
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card._stub = LOW_STUB_WIDTH if is_low else STUB_WIDTH
	card.disabled = not (is_won or SaveProfile.is_open(Save.data, airport))
	card.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	var row: HBoxContainer = Ui.row(card, 0)
	row.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(EDGE)
	)
	card._add_picture(row, LOW_PICTURE_WIDTH if is_low else PICTURE_WIDTH)
	card._add_words(row, is_low)
	card._add_stub(row, is_low)
	var least: float = LOW_HEIGHT if is_low else HEIGHT
	var fit: Callable = func() -> void:
		card.custom_minimum_size.y = maxf(least, row.get_combined_minimum_size().y + 2.0 * EDGE)
	fit.call()
	row.minimum_size_changed.connect(fit)
	if card.disabled:
		card.modulate = LOCKED
	return card


func _add_picture(parent: Control, width: float) -> void:
	var texture: Texture2D = load("res://assets/textures/airports/%s.png" % id)
	var picture: TextureRect = Ui.picture(parent, texture, 0.0)
	picture.custom_minimum_size.x = width
	picture.size_flags_vertical = Control.SIZE_FILL
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if disabled:
		picture.modulate = Color(0.86, 0.86, 0.9, 0.8)


func _add_words(parent: Control, is_low: bool) -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4 if is_low else 10)
	parent.add_child(margin)
	var words: VBoxContainer = Ui.column(margin, 2)
	Ui.paragraph(words, "AIRPORT_" + id.to_upper(), &"PaperHeading", 80.0)
	var text: Label = Ui.paragraph(words, "AIRPORT_%s_TEXT" % id.to_upper(), &"PaperSmall", 80.0)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var state: Label = Ui.paragraph(
		words, _state(), &"PaperNote" if disabled else &"PaperStrong", 80.0
	)
	state.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


## The day it stands at, or what has to happen before it opens.
func _state() -> String:
	if not disabled:
		return _tr("SELECT_DAY").format({"day": SaveProfile.day(Save.data, id)})
	if not Edition.airports().has(id):
		return _tr("SELECT_FULL_GAME")
	var opener: String = _tr("AIRPORT_" + Catalog.needs(id)[0].to_upper())
	return _tr("SELECT_LOCKED").format({"airport": opener})


func _add_stub(parent: Control, is_low: bool) -> void:
	var stub: VBoxContainer = Ui.column(parent, 0)
	stub.custom_minimum_size.x = _stub
	stub.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.label(stub, "SELECT_GATE", &"PaperNote").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var number: String = str(Catalog.airports().find(id) + 1)
	var big: Label = Ui.label(stub, number, &"PaperHuge", false)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if disabled:
		return
	var row: HBoxContainer = Ui.row(stub, 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var side: float = 28.0 if is_low else 34.0
	if SaveProfile.has_star(Save.data, id):
		Ui.picture(row, Ui.icon("star"), side).modulate = Tokens.GO_EDGE
	MedalBox.add_earned(row, SaveProfile.medals(Save.data, id), side)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)


func _draw() -> void:
	var x: float = size.x - _stub - 5.0
	draw_dashed_line(Vector2(x, 6.0), Vector2(x, size.y - 6.0), Tokens.PAPER_LINE, 3.0, DASH)
