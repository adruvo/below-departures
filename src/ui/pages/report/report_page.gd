class_name ReportPage
extends BoardPage
## What the day brought: bags, reasons, contracts, money, medals, and one thing to do better. The
## hall stays in sight beside it, at the place where most of it went wrong.

## A part that the player wants in the hand when the night begins.
signal part_wanted(kind: String)

const WIDTH: float = 880.0
## Narrowest column of words beside numbers.
const WORDS: float = 130.0
const FLAPS: float = 88.0
## Below this the thing for tomorrow lies on the sheet.
const LEAST_BESIDE: float = 1500.0
## How far from the edge the note lies, and how high over the bottom.
const NOTE_EDGE: float = 130.0
const NOTE_LOW: float = 230.0
const PLACE_HIGH: float = 0.4

var report: DayReport

var _port: Port
## The day that ends the campaign.
var _is_ending: bool = false
var _flaps: FlapText
var _count: Label
var _columns: HBoxContainer
var _losses: VBoxContainer
var _rows: Array[LossRow] = []
## All causes but the worst.
var _more_causes: Array[Control] = []
var _news: DayNews
## What became of the wishes, each with a way to the place.
var _verdicts: Array[WishVerdict] = []
var _pin: PlacePin
var _note: TipNote
## What is not for the first look on a day with more to say than the sheet can hold.
var _rest: VBoxContainer
var _more: Button
var _items: Array[CanvasItem] = []


static func create(port: Port, is_ending: bool = false) -> ReportPage:
	var page: ReportPage = ReportPage.new()
	page.name = "ReportPage"
	page._port = port
	page._is_ending = is_ending
	page.width = WIDTH
	page.align = Vector2(0.0, 0.0)
	page.shade = 0.0
	return page


func rows() -> Array[LossRow]:
	return _rows


func verdicts() -> Array[WishVerdict]:
	return _verdicts


func note() -> TipNote:
	return _note


## The way to what lies below the fold, null where nothing does.
func more_button() -> Button:
	return _more


func _on_changed(what: StringName) -> void:
	if what == AirportReader.ADVICE and _note != null:
		_port.read.reports.look_at_advice(report)
		_add_note()


func _exit_tree() -> void:
	_port.stage.eye = Stage.MIDDLE


func _steps() -> Array[Callable]:
	return [
		_read,
		_build_head,
		_build_losses,
		_build_news,
		_build_contracts,
		_build_till,
		_build_medals,
		_build_tip,
		_fold_rest
	]


func _read() -> void:
	_port.read.changed.connect(_on_changed)
	if report == null:
		report = _port.read.reports.last_day()


## The day that ends the game or an airport says so, also when much of it went wrong.
func _headline() -> String:
	if _is_ending:
		return "REPORT_TITLE_HOME"
	if report.is_goal_new:
		return "REPORT_TITLE_GOAL" if report.is_fine() else "REPORT_TITLE_GOAL_ROUGH"
	return "REPORT_TITLE_GOOD" if report.all_met() else "REPORT_TITLE_BAD"


func _build_head() -> void:
	var line: HBoxContainer = Ui.row(head, 20)
	var words: VBoxContainer = Ui.column(line, 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var small: String = tr("REPORT_SMALL").format({"day": report.day})
	Ui.label(words, small, &"PaperNote", false)
	Ui.paragraph(words, _headline(), &"PaperTitle", 200.0)
	var result: VBoxContainer = Ui.column(line, 6)
	var percent: String = "%d%%" % report.percent()
	_flaps = FlapText.create(percent.length(), FLAPS)
	_flaps.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	result.add_child(_flaps)
	var caught: Dictionary = {
		"delivered": Amounts.number(report.delivered), "planned": Amounts.number(report.planned)
	}
	_count = Ui.label(result, tr("REPORT_CAUGHT").format(caught), &"PaperNote", false)
	Ui.space(head, 4.0)
	head.add_child(PaperRule.create(true))


func _build_losses() -> void:
	var list: VBoxContainer = Ui.column(body, 0)
	_losses = list
	if report.losses.is_empty():
		_items.append(Ui.paragraph(list, "REPORT_NOTHING_LOST", &"PaperLead", 200.0))
		return
	Ui.label(list, "REPORT_LOST", &"PaperLead")
	for loss: LossNow in report.losses:
		var row: LossRow = LossRow.create(loss)
		row.wanted.connect(_show_place.bind(row))
		list.add_child(row)
		_rows.append(row)
		_items.append(row)
		if _rows.size() > 1:
			_more_causes.append(row)
	if report.other_bags > 0:
		var more: String = tr("REPORT_MORE_CAUSES").format({"count": report.other_bags})
		_more_causes.append(Ui.label(list, more, &"PaperNote", false))
		_items.append(_more_causes[-1])


func _build_news() -> void:
	if not report.finds.is_empty() or not report.stories.is_empty():
		_news = DayNews.create(report)
		body.add_child(_news)
		_items.append(_news)


func _build_contracts() -> void:
	_columns = Ui.row(body, 40)
	var left: VBoxContainer = Ui.column(_columns, 4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.35
	_add_contracts(left)


func _build_till() -> void:
	var right: VBoxContainer = Ui.column(_columns, 4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_till(right)


func _add_contracts(parent: Control) -> void:
	Ui.label(parent, "REPORT_CONTRACTS", &"PaperLead")
	for contract: ContractDay in report.contracts:
		var row: HBoxContainer = Ui.row(parent, 10)
		_items.append(row)
		var ink: Color = Tokens.good() if contract.is_met else Tokens.bad()
		var mark: Texture2D = Ui.icon("check" if contract.is_met else "cross")
		Ui.picture(row, mark, 24.0).modulate = ink
		var title: Label = Ui.paragraph(row, contract.title, &"PaperBody", WORDS)
		title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for stamp: int in contract.stamps:
			Ui.picture(row, Ui.icon("stamp"), 28.0)
		Ui.label(row, "%d%%" % contract.percent, &"PaperNumber", false)
		var target: String = tr("REPORT_OF").format({"percent": contract.target})
		Ui.label(row, target, &"PaperNote", false).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if contract.wish != null:
			var verdict: WishVerdict = WishVerdict.create(contract.wish)
			verdict.wanted.connect(_show_verdict.bind(verdict))
			parent.add_child(verdict)
			_verdicts.append(verdict)
			_items.append(verdict)
		if not contract.warning.is_empty():
			var warning: Label = Ui.paragraph(parent, contract.warning, &"PaperSmall", 200.0)
			warning.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			warning.add_theme_color_override("font_color", Tokens.bad())
	if report.more_met > 0:
		var more: String = tr("REPORT_MORE_MET").format({"count": report.more_met})
		Ui.label(parent, more, &"PaperNote", false)


func _add_till(parent: Control) -> void:
	Ui.label(parent, "REPORT_TILL", &"PaperLead")
	if report.growth >= 0:
		_line(parent, "REPORT_RECORD", Amounts.number(report.record))
		_line(parent, "REPORT_GROWTH", "+%d%%" % report.growth)
	_line(parent, "REPORT_FEES", "+" + Amounts.money(report.fees))
	var pays: String = tr("REPORT_REWARDS")
	if report.half_below > 0:
		pays = tr("REPORT_REWARDS_HALF").format({"percent": report.half_below})
	_line(parent, pays, "+" + Amounts.money(report.rewards))
	if report.fines > 0:
		_line(parent, "REPORT_FINES", Amounts.money(-report.fines), Tokens.bad())
	parent.add_child(PaperRule.create(false, Tokens.INK))
	var is_loss: bool = report.balance() < 0
	var total: String = ("" if is_loss else "+") + Amounts.money(report.balance())
	_line(parent, "REPORT_TONIGHT", total, Tokens.INK, &"PaperStrong")


func _line(
	parent: Control,
	text: String,
	value: String,
	ink: Color = Tokens.INK,
	look: StringName = &"PaperBody"
) -> void:
	var row: HBoxContainer = Ui.row(parent)
	_items.append(row)
	var words: Label = Ui.paragraph(row, text, look, WORDS)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var number: Label = Ui.label(row, value, &"PaperNumber", false)
	number.add_theme_color_override("font_color", ink)


func _build_medals() -> void:
	body.add_child(PaperRule.create())
	var row: HBoxContainer = Ui.row(body, 12)
	_items.append(row)
	for medal: MedalDay in report.medals:
		row.add_child(MedalBox.create(medal))
	if not report.is_goal_reached:
		Ui.paragraph(body, "REPORT_MEDALS_LATER", &"PaperTiny", 200.0)
	_push()
	_way_on("REPORT_NEXT")


func _build_tip() -> void:
	_pin = PlacePin.create(_port.stage)
	add_child(_pin)
	move_child(_pin, 0)
	_add_note()


## A day with more to say than the sheet can hold: the worst cause, the wishes and what was found
## stay, and everything else lies below one fold. Nothing scrolls before it is wanted.
func _fold_rest() -> void:
	if body.get_combined_minimum_size().y <= room_for_sheet():
		return
	_more = Ui.button(foot, report.words_for_the_rest(), &"PlainButton", _toggle_rest)
	foot.move_child(_more, 0)
	_rest = Ui.column(body, Tokens.GAP)
	_rest.visible = false
	var others: VBoxContainer = Ui.column(_rest, 0)
	for more: Control in _more_causes:
		more.reparent(others)
	for part: Node in body.get_children():
		if part not in [_losses, _news, _rest]:
			part.reparent(_rest)
	for verdict: WishVerdict in _verdicts:
		verdict.reparent(body)


func _toggle_rest() -> void:
	_rest.visible = not _rest.visible
	_more.text = "REPORT_FOLD" if _rest.visible else report.words_for_the_rest()
	Audio.play(&"ui_confirm")


## Beside the clipboard, or on it where there is no room.
func _add_note() -> void:
	if _note != null:
		_note.free()
	var part: PartForSale = _port.read.shop.part_of(report.tip_part)
	var is_beside: bool = _is_beside()
	_note = TipNote.create(report, part.price if part != null else -1, is_beside)
	_note.part_wanted.connect(
		func(kind: String) -> void:
			part_wanted.emit(kind)
			finish()
	)
	if is_beside:
		add_child(_note)
	else:
		var sheet_of_it: VBoxContainer = body if _rest == null else _rest
		sheet_of_it.add_child(_note)
		sheet_of_it.move_child(_note, 1 if _rest == null else 0)


func _is_beside() -> bool:
	return get_viewport_rect().size.x >= LEAST_BESIDE


func _fit() -> void:
	super()
	if _note == null:
		return
	if _is_beside() != (_note.get_parent() == self):
		_add_note()
	if _note.get_parent() != self:
		return
	_note.reset_size()
	var free: float = board.position.x + board.size.x
	var left: float = maxf(free + 40.0, size.x - NOTE_EDGE - _note.size.x)
	_note.position = Vector2(
		minf(left, size.x - _note.size.x - 20.0), size.y - NOTE_LOW - _note.size.y
	)


func _on_shown() -> void:
	_flaps.show_text("%d%%" % report.percent())
	Audio.play(&"money")
	_reveal_later(_items)
	var free: float = board.position.x + board.size.x
	if _is_beside():
		_port.stage.eye = Vector2((free + size.x) * 0.5 / size.x, PLACE_HIGH)
	for row: LossRow in _rows:
		if row.loss.has_place():
			_show_place(row)
			return


func _show_place(row: LossRow) -> void:
	_go_to(row, row.loss.cell, row.loss.bags)


func _show_verdict(verdict: WishVerdict) -> void:
	_go_to(verdict, verdict.wish.cell, 1)


func _go_to(chosen: Control, cell: Vector2i, bags: int) -> void:
	for row: LossRow in _rows:
		row.is_chosen = row == chosen
	for verdict: WishVerdict in _verdicts:
		verdict.is_chosen = verdict == chosen
	_pin.show_over(cell, bags)
	_port.stage.place_wanted.emit(cell)
