class_name ContractPage
extends CardsPage
## The letters of the evening. By a calendar everybody who writes may get a yes, and one card says
## what tonight is about; elsewhere it is one new contract a night, out of three.

signal signed(contract: String)
## The player does not want to wait for the next card, and it lies on the table now.
signal news_heard

## So long the stamp is to be seen, unless a press is quicker.
const STAMP_SECONDS: float = 0.75
const OTHERS_FADE: float = 0.45
## More letters than this would be too small to read. The others lie below.
const MOST: int = 3

var _port: Port
## Null where no calendar tells what comes tonight.
var _evening: EveningNow
## Letters that lie below the others.
var _pile: Array[Letter] = []
## Letters without an answer that lie below the others now.
var _aside: Array[Letter] = []
var _back: Button
var _skip: Button
## What the evening is about, null without a calendar.
var _story: Label
var _news: Button
var _left: float = 0.0
## The player was told that letters without an answer lie here.
var _was_warned: bool = false


static func create(port: Port) -> ContractPage:
	var page: ContractPage = ContractPage.new()
	page.name = "ContractPage"
	page._port = port
	page._evening = port.read.evening.tonight()
	return page


## The letter for a contract, of the first person who wants it unless another one is named.
func letter_of(id: String, person: String = "") -> ContractLetter:
	for sheet: ContractLetter in sheets:
		if sheet.letter.id == id and (person.is_empty() or sheet.letter.person_id == person):
			return sheet
	return null


## The way to the next card on a quiet evening, null on every other one.
func news_button() -> Button:
	return _news


func skip_button() -> Button:
	return _skip


func _steps() -> Array[Callable]:
	_pile = _port.read.contracts.offers()
	var steps: Array[Callable] = [_build]
	for place: int in mini(_pile.size(), MOST):
		steps.append(_turn_over)
	steps.append(_name_way_on)
	return steps


func _build() -> void:
	set_process(false)
	if _evening == null:
		_title("CONTRACTS_TITLE", "CONTRACTS_TEXT")
	else:
		_write_card()
	_skip = Ui.button(foot, "", &"LooseButton", _put_aside)
	_back = Ui.button(foot, "LETTERS_BACK", &"LooseButton", _turn_back)
	_name_way_on()
	first = _skip
	if _evening != null and _evening.is_quiet:
		_news = Ui.button(foot, "EVENING_QUIET_ASK", &"LooseButton", _hear_news)


## What tonight is about in one line above the letters. What else there is lies in the corners.
func _write_card() -> void:
	_line(_evening.title, &"CaseTitle")
	_story = _line(_evening.story, &"CaseBody")
	_name_flights()
	var heard: PackedStringArray = []
	if not _evening.rumour.is_empty():
		heard.append(_evening.rumour)
		_add_slip(TableSlip.create("EVENING_RUMOUR", heard, PeopleText.face("tobias")))
	var changes: PackedStringArray = []
	for contract: String in _evening.left:
		changes.append(tr("EVENING_FAREWELL").format({"contract": contract}))
	for contract: String in _evening.gave_up:
		changes.append(tr("EVENING_GAVE_UP").format({"contract": contract}))
	for part: String in _evening.parts:
		changes.append(tr("EVENING_BRINGS").format({"part": tr(PartCatalog.title(part))}))
	if not changes.is_empty():
		_add_slip(TableSlip.create("", changes))


## Whoever flies tomorrow in any case, so that nobody comes as a surprise.
func _name_flights() -> void:
	if _evening.flying.is_empty():
		return
	var row: HBoxContainer = Ui.row(_words, 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.label(row, "LETTER_TOMORROW", &"CaseSmall")
	row.add_child(PlateRow.create(_evening.flying))
	if not _evening.guests.is_empty():
		var names: String = ", ".join(_evening.guests)
		Ui.label(row, tr("LETTER_GUEST").format({"flights": names}), &"CaseSmall", false)


func _line(text: String, look: StringName) -> Label:
	var line: Label = Ui.label(_words, text, look, false)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line


## One line as long as the picture is wide enough for it, two before a word would be cut.
func _fit() -> void:
	if _story != null and is_inside_tree():
		var edge: float = _plate.get_theme_stylebox(&"panel").get_minimum_size().x
		var room: float = size.x - 2.0 * EDGE - edge
		_story.autowrap_mode = TextServer.AUTOWRAP_OFF
		_story.custom_minimum_size.x = 0.0
		if _story.get_minimum_size().x > room:
			_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_story.custom_minimum_size.x = room
	super()


## The next letter of the pile lies on the table.
func _turn_over() -> void:
	var letter: Letter = _pile.pop_front()
	var sheet: ContractLetter = ContractLetter.create(letter)
	sheet.wanted.connect(_sign.bind(sheet))
	if sheets.is_empty():
		first = sheet.sign_button()
	_add_sheet(sheet)


func _name_way_on() -> void:
	_was_warned = false
	_back.visible = not _aside.is_empty()
	if not _pile.is_empty():
		_skip.text = Counted.text("LETTERS_BELOW", _pile.size()).format({"count": _pile.size()})
	elif _evening != null and (sheets.is_empty() or _is_all_said()):
		_skip.text = "EVENING_GO_ON"
	elif sheets.any(func(sheet: ContractLetter) -> bool: return sheet.is_answered):
		_skip.text = "LETTERS_REST"
	else:
		_skip.text = "CONTRACTS_SKIP"


func _sign(sheet: ContractLetter) -> void:
	var letter: Letter = sheet.letter
	var refusal: StringName = _port.orders.sign_contract(letter.id, letter.person_id)
	if not refusal.is_empty():
		Audio.play(&"ui_error")
		return
	Audio.play(&"stamp")
	sheet.show_signed()
	for other: ContractLetter in sheets:
		if other == sheet or other.is_answered:
			continue
		if _evening == null:
			other.modulate.a = OTHERS_FADE
			other.sign_button().disabled = true
		elif other.letter.id == letter.id:
			other.modulate.a = OTHERS_FADE
			other.show_postcard()
	signed.emit(letter.id)
	if _evening != null and not _is_all_said():
		_name_way_on()
		UiOverlay.focus(_next_button())
		return
	foot.modulate.a = 0.0
	foot.process_mode = Node.PROCESS_MODE_DISABLED
	_left = STAMP_SECONDS
	set_process(true)


## Whether every letter on the table has its answer.
func _is_all_said() -> bool:
	return sheets.all(func(sheet: ContractLetter) -> bool: return sheet.is_answered)


func _next_button() -> Button:
	for sheet: ContractLetter in sheets:
		if not sheet.is_answered:
			return sheet.sign_button()
	return _skip


## These letters can wait. Below them lie the others.
func _put_aside() -> void:
	if _pile.is_empty():
		finish()
		return
	_aside.append_array(_unanswered())
	_lay_out_letters()


## Those that were put aside come back to the table.
func _turn_back() -> void:
	_pile = _aside + _unanswered() + _pile
	_aside = []
	_lay_out_letters()


func _unanswered() -> Array[Letter]:
	var letters: Array[Letter] = []
	for sheet: ContractLetter in sheets:
		if not sheet.is_answered:
			letters.append(sheet.letter)
	return letters


func _lay_out_letters() -> void:
	_clear_sheets()
	for place: int in mini(_pile.size(), MOST):
		_turn_over()
	foot.modulate.a = 1.0
	foot.process_mode = Node.PROCESS_MODE_INHERIT
	_name_way_on()
	_fit.call_deferred()
	UiOverlay.focus(_next_button())


## Nobody throws away a letter by a key pressed once too often: the first press only asks.
func _leave() -> void:
	var waiting: int = _pile.size() + _unanswered().size()
	if waiting == 0 or _was_warned:
		finish()
		return
	_was_warned = true
	_skip.text = Counted.text("LETTERS_LEAVE", waiting).format({"count": waiting})
	UiOverlay.focus(_skip)


func _hear_news() -> void:
	if _port.orders.hear_news().is_empty():
		Audio.play(&"ui_confirm")
		UiOverlay.close(self)
		news_heard.emit()


func _process(delta: float) -> void:
	if not is_shown:
		return
	_left -= delta
	if _left <= 0.0:
		_go_on()


func _go_on() -> void:
	set_process(false)
	_left = 0.0
	_put_aside()


func _input(event: InputEvent) -> void:
	super(event)
	if _left > 0.0 and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_go_on()
