class_name WishVerdict
extends PanelContainer
## What became of the wish of an airline, below its line in the report: kept or not, which bag was
## the first that did not, and the way to the place where that happened.

signal wanted

const ICON: float = 24.0

var wish: WishNow
## The hall shows this place now.
var is_chosen: bool = false:
	set(value):
		is_chosen = value
		queue_redraw()

var _show: Button


static func create(new_wish: WishNow) -> WishVerdict:
	var verdict: WishVerdict = WishVerdict.new()
	verdict.wish = new_wish
	verdict.theme_type_variation = &"PaperInset"
	verdict._build()
	return verdict


func show_button() -> Button:
	return _show


func words() -> String:
	match wish.state:
		WishNow.State.KEPT:
			return "WISH_KEPT"
		WishNow.State.TOO_FEW:
			return "WISH_TOO_FEW"
	return "WISH_BROKEN"


func _build() -> void:
	var line: HBoxContainer = Ui.row(self, 12)
	var icon: TextureRect = Ui.picture(line, Ui.icon("wish"), ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var ink: Color = Tokens.INK_SOFT
	if wish.state == WishNow.State.KEPT:
		ink = Tokens.good()
	elif wish.state == WishNow.State.BROKEN:
		ink = Tokens.bad()
	icon.modulate = ink
	var column: VBoxContainer = Ui.column(line, 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: String = "%s: %s" % [wish.title, tr(words())]
	for text: String in [title, wish.slip]:
		if not text.is_empty():
			var label: Label = Ui.paragraph(column, text, &"PaperSmall", 160.0)
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	(column.get_child(0) as Label).add_theme_color_override("font_color", ink)
	if wish.has_place():
		_show = Ui.button(line, "REPORT_SHOW", &"PlainSmall", wanted.emit)
		_show.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	if is_chosen:
		draw_rect(Rect2(Vector2.ZERO, size), Tokens.CHOSEN_ROW)
