class_name NewsSlip
extends PanelContainer
## What goes wrong tomorrow and what helps, on top of the list. The night is there to do something
## about it.

signal place_wanted(cell: Vector2i)

const ICON: float = 28.0

var _icon: TextureRect
var _title: Label
var _answer: Label
var _show: Button
var _worry: WorryNow


func _init() -> void:
	theme_type_variation = &"PaperInset"
	var column: VBoxContainer = Ui.column(self, 6)
	var row: HBoxContainer = Ui.row(column, 10)
	_icon = Ui.picture(row, Ui.icon("warning"), ICON)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_title = Ui.paragraph(row, "", &"PaperStrong", 100.0)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_answer = Ui.paragraph(column, "", &"PaperSmall", 100.0)
	for label: Label in [_title, _answer]:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_show = Ui.button(column, "OPENING_SHOW", &"PlainSmall", _go_there)
	_show.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	visible = false


func show_worry(worry: WorryNow) -> void:
	visible = worry != null
	_worry = worry
	if worry == null:
		return
	_icon.texture = Ui.icon(worry.icon)
	_icon.modulate = tint(worry.icon)
	_title.text = worry.title
	_answer.text = worry.detail
	_answer.visible = not worry.detail.is_empty()
	_show.visible = worry.has_place()


## Without room for more only the news itself stands here.
func set_short(is_short: bool) -> void:
	_answer.visible = not _answer.text.is_empty() and not is_short


## The sign for trouble has its own colors.
static func tint(icon: String) -> Color:
	match icon:
		"warning":
			return Color.WHITE
		"tag":
			return Tokens.INK_SOFT
	return Tokens.ALARM


func text() -> String:
	return _title.text if has_news() else ""


func has_news() -> bool:
	return _worry != null


func show_button() -> Button:
	return _show


func _go_there() -> void:
	place_wanted.emit(_worry.cell)
