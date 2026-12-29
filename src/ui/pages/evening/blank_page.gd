class_name BlankPage
extends Page
## Page eight of the notebook. There is nothing on it but one word, and that is not in the
## handwriting of the seven others.

const SIZE: Vector2 = Vector2(520.0, 700.0)
## Nobody turns it with the key that they were pressing anyway.
const FIRST_KEY: float = 1.2

var _sheet: PanelContainer
var _passed: float = 0.0


static func create() -> BlankPage:
	var page: BlankPage = BlankPage.new()
	page.name = "BlankPage"
	page.shade = 0.55
	return page


func _process(delta: float) -> void:
	_passed += delta


func _build() -> void:
	_sheet = Ui.panel(self, &"LooseSheet")
	_sheet.custom_minimum_size = SIZE
	_sheet.rotation_degrees = -1.6
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	_sheet.add_child(margin)
	var lines: VBoxContainer = Ui.column(margin, 12)
	var number: Label = Ui.label(lines, "8", &"PaperNote", false)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var word: Label = Ui.label(lines, "ENDING_PAGE", &"PaperTitle")
	word.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var note: Label = Ui.paragraph(lines, "ENDING_PAGE_NOTE", &"PaperNote", 200.0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	first = Ui.button(lines, "ENDING_PAGE_TURN", &"GoButton", finish)
	first.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func finish() -> void:
	if _passed > FIRST_KEY:
		super()


func _fit() -> void:
	if _sheet == null:
		return
	_sheet.reset_size()
	_sheet.pivot_offset = _sheet.size * 0.5
	_sheet.position = ((size - _sheet.size) * 0.5).round()
