class_name ConfirmDialog
extends Page
## A question on a luggage tag. The focus starts on the answer that costs nothing.
##
##   var dialog := ConfirmDialog.create("LAND_TITLE", text, "LAND_BUY")
##   UiOverlay.open(content, dialog, self)
##   dialog.finished.connect(...)

signal finished(confirmed: bool)

const WIDTH: float = 680.0
const HOLE: float = 20.0
const HOLE_LEFT: float = 40.0

var _title: String
var _message: String
var _confirm_text: String
var _cancel_text: String
## What it asks for takes something away.
var _is_risky: bool = false
## Something else to do that answers nothing, below the words.
var _aside_text: String = ""
var _aside: Callable
var _tag: PanelContainer
var _confirm: Button
var _cancel: Button


## All texts are translation keys or plain text. Without a `cancel_text` there is nothing
## to decide, only something to read.
static func create(
	title: String, message: String, confirm_text: String, cancel_text: String = "COMMON_CANCEL"
) -> ConfirmDialog:
	var dialog: ConfirmDialog = ConfirmDialog.new()
	dialog.name = "ConfirmDialog"
	dialog._title = title
	dialog._message = message
	dialog._confirm_text = confirm_text
	dialog._cancel_text = cancel_text
	dialog.hides_tools = false
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	return dialog


## A question whose yes takes something away: it is red, and the no is the way on.
static func warn(
	title: String, message: String, confirm_text: String, cancel_text: String = "COMMON_CANCEL"
) -> ConfirmDialog:
	var dialog: ConfirmDialog = create(title, message, confirm_text, cancel_text)
	dialog._is_risky = true
	return dialog


func offer(text: String, action: Callable) -> void:
	_aside_text = text
	_aside = action


func confirm_button() -> Button:
	return _confirm


func cancel_button() -> Button:
	return _cancel


func _build() -> void:
	_tag = Ui.panel(self, &"TagPanel")
	_tag.custom_minimum_size.x = minf(WIDTH, size.x - 40.0)
	_tag.draw.connect(_draw_hole)
	var words: VBoxContainer = Ui.column(_tag, 10)
	Ui.paragraph(words, _title, &"PaperTitle", 200.0)
	Ui.paragraph(words, _message, &"PaperBody", 200.0)
	if not _aside_text.is_empty():
		var aside: Button = Ui.button(words, _aside_text, &"PlainSmall", _aside)
		aside.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Ui.space(words, 8.0)
	var row: HBoxContainer = Ui.row(words, 16)
	if _is_risky:
		_confirm = Ui.button(row, _confirm_text, &"RiskButton", _answer.bind(true))
		_add_gap(row)
		_cancel = Ui.button(row, _cancel_text, &"GoButton", _answer.bind(false))
	else:
		_cancel = Ui.button(row, _cancel_text, &"PlainButton", _answer.bind(false))
		_add_gap(row)
		_confirm = Ui.button(row, _confirm_text, &"GoButton", _answer.bind(true))
	_cancel.visible = not _cancel_text.is_empty()
	for button: Button in [_confirm, _cancel]:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	first = _cancel if _is_risky else _confirm


static func _add_gap(row: Control) -> void:
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)


func _fit() -> void:
	if _tag == null:
		return
	_tag.reset_size()
	_tag.position = ((size - _tag.size) * Vector2(0.5, 0.42)).round()


func _leave() -> void:
	_answer(false)


func _answer(is_yes: bool) -> void:
	if is_queued_for_deletion():
		return
	finish()
	finished.emit(is_yes)


func _draw_hole() -> void:
	var middle: Vector2 = Vector2(HOLE_LEFT, _tag.size.y * 0.5)
	_tag.draw_circle(middle, HOLE, Tokens.KRAFT, true, -1.0, true)
	_tag.draw_circle(middle, HOLE * 0.65, Tokens.CASE, true, -1.0, true)
