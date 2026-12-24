class_name PartLabel
extends VBoxContainer
## The paper label of the part the player pointed at: what it does and what is wrong with it, its
## rule or the side that goes first, and the ways to turn or remove it. It hangs on a dotted line.

## The player is done with it.
signal closed_by_player
signal resized_itself

const WIDTH: float = 546.0
const SHORT_WIDTH: float = 432.0
const PICTURE: float = 72.0
const SHORT_PICTURE: float = 52.0
const LOOK_SECONDS: float = 0.5

## Null while it is closed.
var part: PartNow
var sheet: RuleSheet

var room: float = 800.0:
	set(value):
		if not is_equal_approx(value, room):
			room = value
			_fit()

var _port: Port
var _tabs: QuestionTabs
var _numbers: Label
var _fault: VBoxContainer
var _flip: Button
var _done: Button
var _is_short: bool = false
var _is_by_key: bool = false
var _until_look: float = 0.0


func set_up(port: Port) -> void:
	_port = port
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	port.read.changed.connect(_on_changed)


## NOWHERE, or a field without a part, closes it.
func show_part(cell: Vector2i, is_by_key: bool = false) -> void:
	var was_open: bool = visible
	part = _port.read.parts.at(cell) if cell != Floors.NOWHERE else null
	_is_by_key = is_by_key
	sheet = null
	_tabs = null
	_flip = null
	Ui.clear(self)
	visible = part != null
	if part == null:
		return
	_build()
	_fit()
	if not was_open:
		Juice.fade_in(self, Tokens.CALM_TIME if Juice.reduced_motion else Tokens.PAPER_TIME)
	if is_by_key or InputHints.device == InputGlyphs.Device.GAMEPAD:
		_focus_first()


func set_short(is_short: bool) -> void:
	if is_short != _is_short:
		_is_short = is_short
		if part != null:
			show_part.call_deferred(part.cell, _is_by_key)


func close() -> void:
	closed_by_player.emit()


func tabs() -> QuestionTabs:
	return _tabs


func done_button() -> Button:
	return _done


## The button that lets bags go so many seconds early, or the side that goes first, by its text.
func button_with(text: String) -> Button:
	for button: Button in find_children("*", "Button", true, false):
		if button.text == text:
			return button
	return null


func lead_button(seconds: int) -> Button:
	return button_with(_lead_text(seconds))


func fault_text() -> String:
	var words: Array[Node] = _fault.find_children("*", "Label", true, false)
	return (words[0] as Label).text if not words.is_empty() else ""


## Whether a number is an answer here and not a part of the bar: while the pointer or the keys are
## at the label.
func owns_digits() -> bool:
	if not is_visible_in_tree() or sheet == null or _is_blocked():
		return false
	return _is_by_key or get_global_rect().has_point(get_global_mouse_position())


## A page lies over everything.
func _is_blocked() -> bool:
	return _done.get_focus_mode_with_override() == Control.FOCUS_NONE


func _input(event: InputEvent) -> void:
	if part == null or not is_visible_in_tree():
		return
	var digit: int = GateDigits.digit_of(event)
	if digit != GateDigits.NONE and owns_digits():
		get_viewport().set_input_as_handled()
		sheet.press_digit(digit)


## Before the tools of the hand, which have the same keys.
func _shortcut_input(event: InputEvent) -> void:
	if part == null or not is_visible_in_tree() or _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		close()
	elif _tabs != null and event is InputEventJoypadButton and _step_of(event) != 0:
		_tabs.step(_step_of(event))
	elif event.is_action_pressed(&"rotate_part") and _flip != null and _port.hand.is_empty():
		_on_flip()
	elif event.is_action_pressed(&"remove") and part.can_be_removed() and _port.hand.is_empty():
		_on_remove()
	else:
		return
	get_viewport().set_input_as_handled()


## The shoulder buttons of a pad go from one question to the next.
static func _step_of(event: InputEvent) -> int:
	return (
		int(event.is_action_pressed(&"wheel_right")) - int(event.is_action_pressed(&"wheel_left"))
	)


func _process(delta: float) -> void:
	_until_look -= delta
	if not visible or _until_look > 0.0:
		return
	_until_look = LOOK_SECONDS
	_show_numbers(_port.read.parts.numbers_of(part.cell))
	if sheet != null:
		sheet.show_digits(owns_digits())


func _width() -> float:
	return SHORT_WIDTH if _is_short else WIDTH


func _picture() -> float:
	return SHORT_PICTURE if _is_short else PICTURE


func _build() -> void:
	var tab_row: MarginContainer = MarginContainer.new()
	tab_row.add_theme_constant_override("margin_left", 16)
	tab_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tab_row)
	var paper: PanelContainer = Ui.panel(self, &"PaperPanel")
	var page: VBoxContainer = Ui.column(paper, 8 if _is_short else Tokens.GAP)
	page.custom_minimum_size.x = _width()
	_build_head(page)
	_fault = Ui.column(page, 0)
	if part.rule != null:
		sheet = RuleSheet.create(_port, part, _width(), _is_short)
		sheet.changed.connect(_on_rule)
		sheet.rewrapped.connect(_fit, CONNECT_DEFERRED)
		var questions: Array[StringName] = _port.read.parts.questions()
		_tabs = QuestionTabs.create(questions, sheet.question, _width() + 10.0)
		_tabs.chosen.connect(_on_question)
		tab_row.add_child(_tabs)
		page.add_child(sheet)
	else:
		Ui.paragraph(page, part.explanation, &"PaperBody", _width())
	if not part.sides.is_empty():
		Ui.label(page, part.sides_title, &"PaperLead")
		var row: HFlowContainer = Ui.flow(page, 10)
		for side: String in part.sides:
			_choice(row, part.sides[side], side == part.first, _on_side.bind(side))
	if part.lead >= 0:
		Ui.label(page, "LEAD_TITLE", &"PaperLead")
		Ui.paragraph(page, "LEAD_TEXT", &"PaperNote", _width())
		var row: HFlowContainer = Ui.flow(page, 10)
		for seconds: int in Lead.SECONDS:
			var button: Button = _choice(
				row, _lead_text(seconds), seconds == part.lead, _on_lead.bind(seconds)
			)
			button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_build_foot(page)
	_show_fault()


func _build_head(page: Control) -> void:
	var head: HBoxContainer = Ui.row(page, 16)
	if not part.sold_as.is_empty():
		Ui.picture(head, PartCatalog.thumbnail(part.sold_as), _picture())
	var words: VBoxContainer = Ui.column(head, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var around: float = _picture() + 16.0 if not part.sold_as.is_empty() else 0.0
	if part.rule != null:
		Ui.paragraph(words, part.title, &"PaperNote", _width() - around)
		Ui.paragraph(words, "RULE_HEAD", &"PaperHeading", _width() - around)
	else:
		Ui.paragraph(words, part.title, &"PaperHeading", _width() - around)
	_numbers = Ui.paragraph(words, "", &"PaperNote", _width() - around)
	_numbers.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_show_numbers(part.numbers)


func _build_foot(page: Control) -> void:
	var foot: HBoxContainer = Ui.row(page, 10)
	if part.can_flip:
		_flip = _with_key(Ui.button(foot, "PANEL_MIRROR", &"PlainButton", _on_flip), &"rotate_part")
	if part.can_be_removed():
		_with_key(Ui.button(foot, "PANEL_REMOVE", &"PlainButton", _on_remove), &"remove")
	var between: Control = Control.new()
	between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(between)
	_done = Ui.button(foot, "GATE_PLAN_DONE", &"GoButton", close)


## A key cap at the right end of a button. Only while keys are in use: a pad walks to the button.
func _with_key(button: Button, action: StringName) -> Button:
	if InputHints.device == InputGlyphs.Device.GAMEPAD or _is_short:
		return button
	KeyMark.put_on(button, action)
	return button


func _choice(row: Control, text: String, is_chosen: bool, action: Callable) -> Button:
	var button: Button = Ui.button(row, text, &"PlainButton", action)
	button.toggle_mode = true
	button.set_pressed_no_signal(is_chosen)
	return button


func _show_numbers(lines: PackedStringArray) -> void:
	var text: String = "\n".join(lines)
	if text != _numbers.text:
		_numbers.text = text
	_numbers.visible = not lines.is_empty()


## What is wrong comes first, and what to do about it.
func _show_fault() -> void:
	Ui.clear(_fault)
	var worry: WorryNow = _port.read.parts.fault_of(part.cell)
	_fault.visible = worry != null
	if sheet != null:
		sheet.hide_preview(_is_short and worry != null)
	if worry == null:
		return
	var slip: PanelContainer = Ui.panel(_fault, &"TroubleNote")
	var row: HBoxContainer = Ui.row(slip, 14)
	Ui.picture(row, Ui.icon("warning"), 34.0)
	var words: VBoxContainer = Ui.column(row, 2)
	for line: Array in [[worry.title, &"PaperStrong"], [worry.detail, &"PaperSmall"]]:
		var look: StringName = line[1]
		var label: Label = Ui.paragraph(words, str(line[0]), look, _width() - 100.0)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _fit() -> void:
	if part == null:
		return
	if sheet != null:
		sheet.fit(room - get_combined_minimum_size().y + sheet.answers_height())
	reset_size()
	resized_itself.emit()


func _focus_first() -> void:
	if sheet != null and sheet.get_child_count() > 0:
		for button: AnswerButton in sheet.answers():
			UiOverlay.focus(button)
			return
	var next: Control = find_next_valid_focus()
	if next != null and is_ancestor_of(next):
		UiOverlay.focus(next)


func _on_question(by: StringName) -> void:
	sheet.ask(by)
	_fit()


func _on_rule(rule: SortRule) -> void:
	if _port.orders.set_rule(part.cell, rule).is_empty():
		Audio.play(&"rule")


func _on_side(side: String) -> void:
	_port.orders.set_first(part.cell, side)
	Audio.play(&"rule")
	_reload()


func _on_lead(seconds: int) -> void:
	_port.orders.set_lead(part.cell, seconds)
	Audio.play(&"rule")
	_reload()


func _on_flip() -> void:
	if _port.orders.flip(part.cell).is_empty():
		Audio.play(&"place")
		_reload()


func _on_remove() -> void:
	if _port.orders.remove(part.cell).is_empty():
		Audio.play(&"erase")
		close()


## Built anew after the click that asked for it is over.
func _reload() -> void:
	show_part.call_deferred(part.cell, _is_by_key)


## Undo may have taken the part away or given it another rule, and what was wrong may be mended.
func _on_changed(what: StringName) -> void:
	if part == null or what != AirportReader.MACHINE:
		return
	var now: PartNow = _port.read.parts.at(part.cell)
	if now == null or now.kind != part.kind:
		close()
		return
	part = now
	if sheet != null:
		sheet.show_as(now.rule)
	_show_fault()
	_fit()


static func _lead_text(seconds: int) -> String:
	return "%d s" % seconds
