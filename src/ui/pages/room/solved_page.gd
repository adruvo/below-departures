class_name SolvedPage
extends BoardPage
## A board of the Model Room is solved: three numbers, each beside those of others.

signal again_wanted
signal next_wanted
signal room_wanted
signal code_wanted

const WIDTH: float = 1080.0

var _card: BoardCard
var _now: BoardNow
var _curves: Array[BoardCurve] = []
var _won: PackedInt32Array = []
var _stamp: StampMark


## `won` are the places of the numbers that are a new best.
static func create(
	card: BoardCard, now: BoardNow, curves: Array[BoardCurve], won: PackedInt32Array
) -> SolvedPage:
	var page: SolvedPage = SolvedPage.new()
	page.name = "SolvedPage"
	page.width = WIDTH
	page._card = card
	page._now = now
	page._curves = curves
	page._won = won
	return page


func _build() -> void:
	var small: Label = Ui.label(head, "", &"PaperNote", false)
	small.text = "%s: %s" % [tr("BOARD_NUMBER").format({"number": _card.number}), _card.title]
	_stamp = StampMark.create(tr("BOARD_SOLVED"), Tokens.good(), 44)
	head.add_child(_stamp)
	var columns: HBoxContainer = Ui.row(body, 36)
	var values: PackedInt32Array = [_now.price, _now.room, _now.time]
	for number: int in values.size():
		_add_number(columns, number, values[number])
	if _curves.any(func(curve: BoardCurve) -> bool: return curve.is_by_bots):
		Ui.paragraph(body, "BOARD_BY_BOTS", &"PaperNote", 200.0)
	Ui.button(foot, "ROOM_BACK", &"PlainButton", _go.bind(room_wanted))
	Ui.button(foot, "BOARD_CODE", &"PlainButton", code_wanted.emit)
	_push()
	Ui.button(foot, "BOARD_IMPROVE", &"PlainButton", _go.bind(again_wanted))
	_way_on("BOARD_NEXT", _go.bind(next_wanted))
	_stamp.press()
	Audio.play(&"stamp")


func _add_number(columns: Control, number: int, value: int) -> void:
	var column: VBoxContainer = Ui.column(columns, 4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.label(column, BoardSlip.NUMBERS[number], &"PaperStrong")
	Ui.label(column, BoardSlip.number_text(number, value), &"PaperTitle", false)
	var note: String = "BOARD_NEW_BEST" if _won.has(number) else ""
	if note.is_empty():
		var best: Dictionary = {"number": BoardSlip.number_text(number, _card.best[number])}
		note = tr("BOARD_BEST").format(best)
	Ui.label(column, note, &"PaperNote")
	column.add_child(CurveView.create(_curves[number]))


func _go(wish: Signal) -> void:
	finish()
	wish.emit()


## Escape looks at the solved board once more.
func _leave() -> void:
	_go(again_wanted)
