class_name BoardSlip
extends PanelContainer
## The slip beside a board of the Model Room: what is asked, its three numbers, and what can be
## done with the machine as a whole.

signal again_wanted
signal clear_wanted
signal answer_wanted
signal room_wanted

const WIDTH: float = 430.0
const TICKS: float = Airport.TICKS_PER_SECOND
const NUMBERS: PackedStringArray = ["BOARD_PRICE", "BOARD_ROOM", "BOARD_TIME"]

var _small: Label
var _title: Label
var _request: Label
var _values: Array[Label] = []
var _bests: Array[Label] = []
var _note: Label
var _answers: Label
var _again: Button
var _clear: Button
var _answer: Button


func _init() -> void:
	theme_type_variation = &"PaperPanel"
	custom_minimum_size.x = WIDTH
	var page: VBoxContainer = Ui.column(self, 8)
	_small = Ui.label(page, "", &"PaperNote", false)
	_title = Ui.label(page, "", &"PaperHeading", false)
	_request = Ui.paragraph(page, "", &"PaperBody", WIDTH - 60.0)
	_request.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var columns: HBoxContainer = Ui.row(page, 10)
	for number: int in NUMBERS.size():
		var column: VBoxContainer = Ui.column(columns, 0)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.label(column, NUMBERS[number], &"PaperNote")
		_values.append(Ui.label(column, "", &"PaperNumber", false))
		_bests.append(Ui.label(column, "", &"PaperNote", false))
	_note = Ui.paragraph(page, "", &"PaperStrong", WIDTH - 60.0)
	_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_answers = Ui.paragraph(page, "", &"PaperBody", WIDTH - 60.0)
	_answers.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_answers.visible = false
	var row: HFlowContainer = Ui.flow(page, 8)
	_again = _button(row, "BOARD_AGAIN", &"GoButton", again_wanted.emit)
	_answer = _button(row, "BOARD_ASK", &"PlainSmall", answer_wanted.emit)
	_clear = _button(row, "BOARD_CLEAR", &"PlainSmall", clear_wanted.emit)
	_button(row, "ROOM_BACK", &"PlainSmall", room_wanted.emit)


## A number of a board as people read it: money, fields or seconds.
static func number_text(number: int, value: int) -> String:
	if value < 0:
		return "-"
	match number:
		0:
			return Amounts.money(value)
		1:
			return str(value)
	return TranslationServer.translate("BOARD_SECONDS").format({"count": "%.1f" % (value / TICKS)})


func show_board(card: BoardCard, now: BoardNow) -> void:
	_small.text = tr("BOARD_NUMBER").format({"number": card.number})
	_title.text = card.title
	_request.text = card.request
	var values: PackedInt32Array = [now.price, now.room, now.time]
	for number: int in values.size():
		_values[number].text = number_text(number, values[number])
		var best: int = card.best[number]
		_bests[number].text = (
			"" if best < 0 else tr("BOARD_BEST").format({"number": number_text(number, best)})
		)
		_bests[number].visible = card.is_solved
	_note.text = _note_of(now)
	_note.visible = not _note.text.is_empty()
	_again.visible = now.is_over or now.is_running
	_again.text = "BOARD_AGAIN" if now.is_over else "BOARD_STOP"
	_clear.visible = not now.is_running
	_answer.visible = now.is_over and not now.is_solved or now.is_silent
	if not now.is_over and not now.is_silent:
		_answers.visible = false
	reset_size()


## What is wrong, each in a few words.
func show_answers(answers: PackedStringArray) -> void:
	var lines: PackedStringArray = []
	for answer: String in answers:
		lines.append("\u2022 " + answer)
	_answers.text = tr("BOARD_NOTHING_WRONG") if lines.is_empty() else "\n".join(lines)
	_answers.visible = true
	reset_size()


func note_text() -> String:
	return _note.text


## For whoever plays with keys: the button that goes on.
func next_button() -> Button:
	return _again


func _note_of(now: BoardNow) -> String:
	if now.is_over and not now.is_solved:
		if now.delivered < now.planned:
			var words: Dictionary = {"count": now.delivered, "all": now.planned}
			return tr("BOARD_MISSED").format(words)
		return tr("BOARD_WISH_MISSED")
	if now.changes_left >= 0 and not now.is_over:
		return Counted.text("BOARD_CHANGES", now.changes_left).format({"count": now.changes_left})
	return ""


func _button(row: Control, text: String, look: StringName, action: Callable) -> Button:
	var button: Button = Ui.button(row, text, look, action)
	button.focus_mode = Control.FOCUS_NONE
	return button
