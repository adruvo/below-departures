class_name WorksPage
extends BoardPage
## What money builds for good: extensions, one-off machines, landmarks and the colours of the
## house. One is chosen, looked at in its place, and built.

## Something new stands, or the house has other colours.
signal built
## The hall shows a work before it is paid, "" for none.
signal look_wanted(work: String)

const WIDTH: float = 1700.0
const LIST_WIDTH: float = 440.0
const TIGHT: float = 1600.0
const WHY_WIDTH: float = 230.0
const SHORT_WHY: float = 110.0
## A little more than an even share of the words, so that no line has to give one away.
const EVEN: float = 1.12

var chosen: WorkNow
var has_called: bool = false

var _port: Port
## The town comes with its plans for the first time tonight.
var _is_first_time: bool = false
var _money: Label
var _says: Label
var _colors: HFlowContainer
var _cards: HBoxContainer
var _list: GridContainer
var _build_it: Button
## Why it cannot be built now.
var _why: Label
var _see: Button
var _buttons: Array[Button] = []
var _back: PanelContainer


static func create(port: Port) -> WorksPage:
	var page: WorksPage = WorksPage.new()
	page.name = "WorksPage"
	page._port = port
	page._is_first_time = port.read.evening.is_works_evening()
	page.width = WIDTH
	page.align = Vector2(0.5, 0.35)
	return page


## The control of a work: its card, or the button with its colours.
func button_of(id: String) -> Button:
	for button: Button in _buttons:
		if button.get_meta(&"work") == id:
			return button
	return null


func build_button() -> Button:
	return _build_it


func see_button() -> Button:
	return _see


func is_looking() -> bool:
	return _back != null and _back.visible


func _steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build_frame]
	steps.append_array(_filling())
	return steps


func _leave() -> void:
	if is_looking():
		_stop_looking()
	else:
		finish()


func _build_frame() -> void:
	var line: HBoxContainer = Ui.row(head, 30)
	Ui.label(line, "WORKS_TITLE", &"PaperTitle")
	var till: HBoxContainer = Ui.row(line, 10)
	till.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_money = Ui.label(till, "", &"PaperMoney", false)
	_says = Ui.paragraph(line, "", &"PaperSmall", 200.0)
	_says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cards = Ui.row(body, 18)
	Ui.button(foot, "COMMON_BACK", &"PlainButton", finish)
	# On a small sheet the colours scroll with the rest, so that the cards keep the room.
	var shelf: BoxContainer = foot
	if _is_tight():
		shelf = body
	_colors = Ui.flow(shelf, 10)
	_colors.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _is_tight():
		_push()
	_see = Ui.button(foot, "WORKS_SEE", &"PlainButton", _look_at_it)
	_why = Ui.paragraph(foot, "", &"PaperNote", SHORT_WHY if _is_tight() else WHY_WIDTH)
	_why.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_build_it = Ui.button(foot, "", &"GoButton", _order)
	_build_it.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for button: Control in [_see, _build_it, _colors]:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Everything new, with the one that was chosen before.
func _fill() -> void:
	for step: Callable in _filling():
		step.call()


## The same in steps, a card in each.
func _filling() -> Array[Callable]:
	var last: String = chosen.id if chosen != null else ""
	var rivals: Array[WorkNow] = []
	var others: Array[WorkNow] = []
	for work: WorkNow in _port.read.works.all():
		# The first question gets the big cards, any other one stands in the list.
		var is_first: bool = rivals.is_empty() or work.choice == rivals[0].choice
		(rivals if not work.choice.is_empty() and is_first else others).append(work)
	var steps: Array[Callable] = [_empty.bind(rivals)]
	for work: WorkNow in rivals:
		steps.append(_add_rival.bind(work))
	for work: WorkNow in others:
		steps.append(_add_line.bind(work))
	steps.append(_add_colors)
	steps.append(_choose_again.bind(last))
	return steps


func _empty(rivals: Array[WorkNow]) -> void:
	chosen = null
	if _list != null:
		_list.free()
	_list = null
	_buttons.clear()
	Ui.clear(_cards)
	Ui.clear(_colors)
	_money.text = Amounts.money(_port.read.till.money)
	_say_question(rivals)


func _add_rival(work: WorkNow) -> void:
	var card: WorkCard = WorkCard.large(work, _is_tight())
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(_cards, card, work)


func _add_line(work: WorkNow) -> void:
	if _list == null:
		_list = _new_list()
	var line: WorkCard = WorkCard.line(work)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(_list, line, work)


## Beside the big cards, or below them in two columns where the sheet is small.
func _new_list() -> GridContainer:
	var list: GridContainer = GridContainer.new()
	list.add_theme_constant_override("h_separation", 10)
	list.add_theme_constant_override("v_separation", 10)
	if _is_tight():
		list.columns = 2
		body.add_child(list)
		body.move_child(list, _cards.get_index() + 1)
	else:
		list.custom_minimum_size.x = LIST_WIDTH
		_cards.add_child(list)
	return list


func _add_colors() -> void:
	for work: WorkNow in _port.read.works.liveries():
		_add(_colors, ColorButton.create(work), work)


func _choose_again(last: String) -> void:
	var start: Button = button_of(last)
	if start == null or last.is_empty():
		start = _first_to_build()
	_choose(start)
	first = start
	if modulate.a > 0.0:
		UiOverlay.focus(start)


func _is_tight() -> bool:
	return get_viewport_rect().size.x < TIGHT


func _add(parent: Control, button: Button, work: WorkNow) -> void:
	parent.add_child(button)
	_buttons.append(button)
	button.focus_entered.connect(_choose.bind(button))
	button.pressed.connect(_on_pressed.bind(button))
	button.mouse_entered.connect(button.queue_redraw)
	assert(work != null)


func _first_to_build() -> Button:
	for button: Button in _buttons:
		var card: WorkCard = button as WorkCard
		if card != null and not card.work.is_built:
			return card
	return _buttons[0]


## Why money buys only one of them, or how to get another.
func _say_question(rivals: Array[WorkNow]) -> void:
	_says.text = "WORKS_TEXT"
	if _port.read.clock.is_day:
		_says.text = "WORKS_DAY"
	elif not rivals.is_empty():
		_says.text = "WORKS_CHOICE_" + rivals[0].choice.to_upper()
		if _is_first_time:
			_says.text = "%s %s" % [tr(_says.text), tr("WORKS_CHOOSE_AND_SAVE")]
		for work: WorkNow in rivals:
			if work.stamps > 0:
				_says.text = tr("WORKS_CHOSEN").format({"stamps": work.stamps})


static func _work_of(button: Button) -> WorkNow:
	var card: WorkCard = button as WorkCard
	return card.work if card != null else (button as ColorButton).work


func _choose(button: Button) -> void:
	chosen = _work_of(button)
	for other: Button in _buttons:
		var work: WorkNow = _work_of(other)
		other.set_pressed_no_signal(other == button or (work.livery >= 0 and work.is_painted))
		other.queue_redraw()
	_show_way_on()


## A press on what is paid paints. On anything else it leads to the button that builds.
func _on_pressed(button: Button) -> void:
	_choose(button)
	if chosen.livery >= 0 and chosen.is_built:
		if not chosen.is_painted:
			_answer(_port.orders.paint(chosen.livery), chosen)
	elif _build_it.visible and not _build_it.disabled:
		UiOverlay.focus(_build_it)


func _show_way_on() -> void:
	var refusal: StringName = _port.orders.can_build(chosen.id) if not chosen.is_built else &""
	_build_it.visible = not chosen.is_built
	_build_it.disabled = not refusal.is_empty()
	_why.visible = _build_it.disabled
	_why.text = Orders.words(refusal)
	if refusal == &"too_expensive":
		var money: String = Amounts.money(chosen.short_of)
		_why.text = tr("WORKS_SHORT").format({"money": money})
	var words: String = "WORKS_BUILD_FOR" if chosen.livery < 0 else "WORKS_PAINT_FOR"
	_build_it.text = tr(words).format({"cost": Amounts.money(chosen.cost)})
	if refusal == &"too_expensive":
		var is_chosen: bool = _port.read.till.saving_id == chosen.id
		_build_it.disabled = is_chosen
		_build_it.text = tr("WORKS_SAVING" if is_chosen else "WORKS_SAVE_FOR")
	_see.visible = chosen.has_model


func _order() -> void:
	if chosen.short_of > 0:
		_save_for_it()
		return
	_answer(_port.orders.build(chosen.id), chosen)


func _save_for_it() -> void:
	if not _port.orders.save_for(chosen.id).is_empty():
		Audio.play(&"ui_error")
		return
	Audio.play(&"ui_confirm")
	Events.toast_requested.emit(tr("TOAST_SAVING").format({"work": chosen.title}))
	if _is_first_time:
		finish()
	else:
		_show_way_on()


func _answer(refusal: StringName, work: WorkNow) -> void:
	if not refusal.is_empty():
		Audio.play(&"ui_error")
		Events.toast_requested.emit(Orders.words(refusal))
		return
	Audio.play(&"stamp")
	built.emit()
	if not work.airline.is_empty():
		has_called = true
		Events.toast_requested.emit("WORKS_CALLED")
	_fill()


## The board goes away, the hall shows the thing where it would stand.
func _look_at_it() -> void:
	if _back == null:
		_back = Ui.panel(self, &"CaseBar")
		var row: HBoxContainer = Ui.row(_back, 18)
		Ui.label(row, "", &"CaseTitle", false)
		Ui.button(row, "COMMON_BACK", &"GoButton", _stop_looking)
	(_back.get_child(0).get_child(0) as Label).text = "  " + chosen.title
	_back.visible = true
	_back.reset_size()
	board.visible = false
	_shade(false)
	look_wanted.emit(chosen.id)
	_fit()
	UiOverlay.focus(_back.get_child(0).get_child(1) as Button)


func _stop_looking() -> void:
	_back.visible = false
	board.visible = true
	_shade(true)
	look_wanted.emit("")
	UiOverlay.focus(_see)


func _shade(is_there: bool) -> void:
	(get_child(0) as Control).visible = is_there


## The question above the cards in lines of one length, not with a last word alone.
func _even_out() -> void:
	var font: Font = _says.get_theme_font(&"font")
	var font_size: int = _says.get_theme_font_size(&"font_size")
	var words: float = font.get_string_size(tr(_says.text), 0, -1, font_size).x
	var line: HBoxContainer = _says.get_parent()
	var room: float = inner_width() - line.get_theme_constant(&"separation") * 2.0
	for index: int in 2:
		room -= (line.get_child(index) as Control).get_combined_minimum_size().x
	var lines: float = ceilf(words / maxf(room, 1.0))
	var wanted: float = room if lines < 2.0 else minf(words / lines * EVEN, room)
	_says.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_says.custom_minimum_size.x = floorf(maxf(wanted, 200.0))


func _fit() -> void:
	if _says != null:
		_even_out()
	super()
	if _back != null:
		_back.position = Vector2((size.x - _back.size.x) * 0.5, size.y - _back.size.y - 24.0)
