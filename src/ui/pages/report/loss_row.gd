class_name LossRow
extends PanelContainer
## One reason why bags stayed: how many, since when, for whom, and the way to the place.

signal wanted

const NUMBER_WIDTH: float = 76.0
const MOST_PLATES: int = 2

var loss: LossNow
## The hall shows this place now.
var is_chosen: bool = false:
	set(value):
		is_chosen = value
		queue_redraw()

var _show: Button


static func create(new_loss: LossNow) -> LossRow:
	var row: LossRow = LossRow.new()
	row.loss = new_loss
	row.theme_type_variation = &"PaperRow"
	row._build()
	return row


func show_button() -> Button:
	return _show


func _build() -> void:
	var line: HBoxContainer = Ui.row(self, Tokens.GAP)
	var number: Label = Ui.label(line, Amounts.number(loss.bags), &"PaperMoney", false)
	number.custom_minimum_size.x = NUMBER_WIDTH
	number.add_theme_color_override("font_color", Tokens.bad())
	var words: VBoxContainer = Ui.column(line, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.paragraph(words, loss.title, &"PaperStrong", 160.0).auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
	)
	Ui.label(words, loss.since, &"PaperNote", false)
	line.add_child(PlateRow.create(loss.flights.slice(0, MOST_PLATES)))
	if loss.flights.size() > MOST_PLATES:
		var more: Label = Ui.label(
			line, "+%d" % (loss.flights.size() - MOST_PLATES), &"PaperNote", false
		)
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if loss.has_place():
		_show = Ui.button(line, "REPORT_SHOW", &"PlainButton", wanted.emit)
		_show.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	if is_chosen:
		draw_rect(Rect2(Vector2.ZERO, size - Vector2(0.0, 2.0)), Tokens.CHOSEN_ROW)
