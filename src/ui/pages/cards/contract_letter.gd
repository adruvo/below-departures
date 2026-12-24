class_name ContractLetter
extends LooseSheet
## The letter of an airline: a head in its colour, what it wants to say, bags, times and halls, the
## catch, the money. Always in this order, so that three of them are quick to compare.

signal wanted

const SYMBOL: float = 42.0
## Two lines, so that the tables of all letters begin at the same height.
const STORY_HEIGHT: float = 62.0
const NAMES_WIDTH: float = 108.0

var letter: Letter

var _sign: Button
var _terms: HBoxContainer


static func create(new_letter: Letter) -> ContractLetter:
	var sheet: ContractLetter = ContractLetter.new()
	sheet.letter = new_letter
	sheet._build_head()
	sheet._build_story()
	sheet._build_terms()
	return sheet


func sign_button() -> Button:
	return _sign


## The stamp comes down where the button was.
func show_signed() -> void:
	_sign.queue_free()
	var stamp: StampMark = StampMark.create(tr("LETTER_SIGNED"), Tokens.STAMP_BLUE, 34)
	stamp.size_flags_vertical = Control.SIZE_SHRINK_END
	_terms.add_child(stamp)
	stamp.press.call_deferred()


func _build_head() -> void:
	var band: PanelContainer = PanelContainer.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face: StyleBoxFlat = MaterialStyles.box(letter.color, 0)
	face.corner_radius_top_left = Tokens.RADIUS_PAPER
	face.corner_radius_top_right = Tokens.RADIUS_PAPER
	face.content_margin_left = 26.0
	face.content_margin_right = 20.0
	face.content_margin_top = 14.0
	face.content_margin_bottom = 16.0
	band.add_theme_stylebox_override("panel", face)
	page.add_child(band)
	var row: HBoxContainer = Ui.row(band, 18)
	Ui.picture(row, Symbols.of(letter.symbol), SYMBOL).modulate = letter.ink
	var words: VBoxContainer = Ui.column(row, -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for line: Label in [
		Ui.label(words, letter.airline, &"PaperTiny", false),
		Ui.paragraph(words, letter.title, &"PaperHeading", 160.0)
	]:
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_theme_color_override("font_color", letter.ink)


func _build_story() -> void:
	var words: VBoxContainer = block(14, 18)
	(words.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var story: Label = Ui.paragraph(words, letter.story, &"PaperStory", 200.0)
	story.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	story.custom_minimum_size.y = STORY_HEIGHT
	var table: VBoxContainer = Ui.column(words, 6)
	_line(table, "LETTER_BAGS", Amounts.number(letter.bags), PlateRow.create(letter.flights))
	_line(table, "LETTER_LEAVES", letter.leaves)
	_line(table, "LETTER_HALLS", letter.halls)
	if letter.catches.is_empty():
		return
	var slip: PanelContainer = Ui.panel(words, &"CatchSlip")
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines: VBoxContainer = Ui.column(slip, 6)
	for need: String in letter.catches:
		var row: HBoxContainer = Ui.row(lines, 12)
		Ui.picture(row, Ui.icon("warning"), 26.0).modulate = Tokens.bad()
		var text: Label = Ui.paragraph(row, need, &"PaperSmall", 160.0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		text.add_theme_color_override("font_color", Tokens.bad())


func _line(parent: Control, name_key: String, value: String, beside: Control = null) -> void:
	parent.add_child(PaperRule.create())
	var row: HBoxContainer = Ui.row(parent, 10)
	Ui.label(row, name_key, &"PaperNote").custom_minimum_size.x = NAMES_WIDTH
	var words: Label = Ui.paragraph(row, value, &"PaperStrong", 60.0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if beside != null:
		row.add_child(beside)


func _build_terms() -> void:
	var words: VBoxContainer = block(0, 16, 22)
	_terms = Ui.row(words, 12)
	var pay: VBoxContainer = Ui.column(_terms, 0)
	pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = Ui.row(pay, 12)
	var money: Label = Ui.label(line, "+" + Amounts.money(letter.reward), &"PaperMoney", false)
	money.add_theme_color_override("font_color", Tokens.good())
	for stamp: int in letter.stamps:
		Ui.picture(line, Ui.icon("stamp"), 32.0)
	var target: String = tr("CONTRACTS_TARGET").format({"percent": letter.target})
	Ui.label(pay, target, &"PaperNote", false)
	_sign = Ui.button(_terms, "LETTER_SIGN", &"GoButton", wanted.emit)
	_sign.size_flags_vertical = Control.SIZE_SHRINK_END
	_sign.set_meta(&"contract", letter.id)
	lift_with(_sign)
