class_name RuleSheet
extends VBoxContainer
## The rule of a part: what is chosen on top, all answers below, the switch that turns it round,
## and what it would have done with the last bags.

signal changed(rule: SortRule)
## The answers need another height than before.
signal rewrapped

## Asked so often it has put away all it can do without, see `fit`.
const LEAVES: int = 4
const LOOK_SECONDS: float = 0.5
const GAP: int = 11
const MOST_DIGITS: int = 10
## So many rows of answers are there without scrolling, and however little room there is.
const GOOD_ROWS: int = 2
const LEAST_ROWS: int = 1

## Without the row of what is chosen: the answers show it, too.
var is_short: bool = false

var rule: SortRule
var question: StringName = SortRule.FLIGHT

var _port: Port
var _cell: Vector2i
var _width: float
var _chosen: ChosenRow = ChosenRow.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _answers: HFlowContainer
var _inside: VBoxContainer
var _except: SwitchLine
var _full: SwitchLine
var _full_hint: Label
var _line: Control = Control.new()
var _preview: PreviewStrip
## There is so little room that the look at the last bags is left out.
var _is_cramped: bool = false
## The rows of the question with the most answers: another question moves nothing.
var _most_rows: int = 0
var _until_look: float = 0.0


static func create(port: Port, part: PartNow, width: float, is_short: bool) -> RuleSheet:
	var sheet: RuleSheet = RuleSheet.new()
	sheet.is_short = is_short
	sheet._port = port
	sheet._cell = part.cell
	sheet._width = width
	sheet.rule = part.rule
	if part.rule.by != SortRule.NONE:
		var is_marked: bool = part.rule.by == SortRule.MARKED
		sheet.question = SortRule.KIND if is_marked else part.rule.by
	sheet._build()
	return sheet


func _build() -> void:
	add_theme_constant_override("separation", 6 if is_short else 14)
	_chosen.visible = not is_short
	add_child(_chosen)
	_line.custom_minimum_size.y = 3.0
	_line.draw.connect(
		func() -> void:
			var end: Vector2 = Vector2(_line.size.x, 1.5)
			_line.draw_dashed_line(Vector2(0.0, 1.5), end, Tokens.PAPER_LINE, 3.0, 7.0)
	)
	_line.visible = not is_short
	add_child(_line)
	# The frame of a chosen plate stands out of it.
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 6)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(margin)
	add_child(_scroll)
	_inside = Ui.column(margin, 8)
	_answers = Ui.flow(_inside, GAP)
	_inside.minimum_size_changed.connect(rewrapped.emit)
	# Where there is little room, all that can be asked goes past in one piece.
	var place: Container = Ui.flow(_inside if is_short else self as Container, GAP)
	_except = SwitchLine.create("RULE_EXCEPT", rule.except)
	_except.toggled.connect(func(_is_on: bool) -> void: _apply(rule.turned_round()))
	place.add_child(_except)
	_full = SwitchLine.create(SortRule.FULL_TITLE, rule.full)
	_full.toggled.connect(func(is_on: bool) -> void: _apply(rule.when_full(is_on)))
	_full.visible = rule.full or _port.read.parts.knows(&"full_ahead")
	place.add_child(_full)
	_full_hint = Ui.paragraph(self, SortRule.FULL_HINT, &"PaperNote", _width)
	_preview = PreviewStrip.new(_port)
	add_child(_preview)
	for one: StringName in _port.read.parts.questions():
		_most_rows = maxi(_most_rows, _rows_of(one))
	_list_answers()
	_show_rule()


func ask(by: StringName) -> void:
	question = by
	_list_answers()
	_show_rule()


## The height the answers may take. More of them can be scrolled. What only looks nice makes room
## first, then the look at the last bags.
func fit(most: float) -> void:
	var row: float = AnswerButton.SIZE.y + GAP
	var rest: float = _inside.get_combined_minimum_size().y - _answers.size.y
	var needed: float = maxf(_most_rows * row - GAP, _answers.size.y) + rest + 12.0
	if most < minf(needed, GOOD_ROWS * row):
		if _line.visible:
			_line.visible = false
		elif _preview.visible:
			_is_cramped = true
			_preview.visible = false
		else:
			_full_hint.visible = false
	PartSettings.fit_scroll(_scroll, needed, maxf(most, LEAST_ROWS * row))


func answers_height() -> float:
	return _scroll.custom_minimum_size.y


## What is wrong with the part takes the room: then there is no look at the last bags.
func hide_preview(is_away: bool) -> void:
	_preview.visible = not is_away and not _is_cramped


func answers() -> Array[AnswerButton]:
	var found: Array[AnswerButton] = []
	for button: AnswerButton in _answers.get_children():
		found.append(button)
	return found


## Null when the flight is not among the answers now.
func answer_of_flight(flight: int) -> AnswerButton:
	for button: AnswerButton in answers():
		if button.option.flight != null and button.option.flight.index == flight:
			return button
	return null


func answer_of_gate(gate: int) -> AnswerButton:
	for button: AnswerButton in answers():
		if button.option.by == SortRule.GATE and button.option.number == gate:
			return button
	return null


func answer_named(name: String) -> AnswerButton:
	for button: AnswerButton in answers():
		if button.option.name == name:
			return button
	return null


func except_switch() -> SwitchLine:
	return _except


func full_switch() -> SwitchLine:
	return _full


func preview_text() -> String:
	return _preview.text()


func show_digits(are_shown: bool) -> void:
	for index: int in mini(_answers.get_child_count(), MOST_DIGITS):
		var button: AnswerButton = _answers.get_child(index)
		button.digit = str((index + 1) % 10) if are_shown else ""


## 1 is the first answer, 0 the tenth.
func press_digit(digit: int) -> bool:
	var index: int = (digit + 9) % 10
	if index >= _answers.get_child_count():
		return false
	var button: AnswerButton = _answers.get_child(index)
	button.pressed.emit()
	return true


## The rule may be another one after undo.
func show_as(new_rule: SortRule) -> void:
	if new_rule.to_fields() == rule.to_fields():
		return
	rule = new_rule
	_show_rule()


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0 and is_visible_in_tree():
		_until_look = LOOK_SECONDS
		_preview.show_preview(_port.read.parts.preview(_cell, rule), rule.is_blank())


func _list_answers() -> void:
	Ui.clear(_answers)
	for option: RuleOption in _port.read.parts.options(question):
		var button: AnswerButton = _button_for(option)
		button.pressed.connect(_on_pressed.bind(option))
		_answers.add_child(button)


func _button_for(option: RuleOption) -> AnswerButton:
	var columns: int = floori((_width - 12.0 + GAP) / (AnswerButton.SIZE.x + GAP))
	var width: float = floorf((_width - 12.0 + GAP) / columns - GAP)
	var is_narrow: bool = option.flight != null or option.by == SortRule.GATE
	return AnswerButton.create(option, rule.has(option), width if is_narrow else 0.0)


func _rows_of(one: StringName) -> int:
	var rows: int = 1
	var right: float = 0.0
	for option: RuleOption in _port.read.parts.options(one):
		var button: AnswerButton = _button_for(option)
		add_child(button)
		var width: float = button.get_combined_minimum_size().x
		button.free()
		if right > 0.0 and right + width > _width - 12.0:
			rows += 1
			right = 0.0
		right += width + GAP
	return rows


func _on_pressed(option: RuleOption) -> void:
	_apply(rule.with(option))


func _apply(new_rule: SortRule) -> void:
	rule = new_rule
	_show_rule()
	changed.emit(rule)


func _show_rule() -> void:
	for button: AnswerButton in answers():
		button.set_pressed_no_signal(rule.has(button.option))
		button.queue_redraw()
	_except.set_pressed_no_signal(rule.except)
	_except.queue_redraw()
	_full.set_pressed_no_signal(rule.full)
	_full.queue_redraw()
	# Everybody except nobody is no rule.
	_except.disabled = rule.full and rule.by == SortRule.NONE
	_full_hint.visible = _full.visible and not is_short and not _is_cramped
	_full_hint.modulate.a = 1.0 if rule.full else 0.0
	var flights: Array[FlightNow] = []
	var words: PackedStringArray = PackedStringArray()
	for option: RuleOption in _port.read.parts.options(rule.by):
		if not rule.has(option):
			continue
		if option.flight != null:
			flights.append(option.flight)
		else:
			words.append(tr(option.text))
	if not flights.is_empty():
		_chosen.show_flights(flights)
	elif not words.is_empty():
		var what: String = ", ".join(words)
		if rule.by == SortRule.GATE:
			what = tr("RULE_GATES").format({"gates": what})
		_chosen.show_words(what)
	elif rule.by == SortRule.NONE and rule.full:
		_chosen.show_words(tr("RULE_EVERYBODY"))
	elif rule.is_blank():
		_chosen.show_words(tr("RULE_SENTENCE_NONE"), true)
	else:
		_chosen.show_words(tr("RULE_NOT_TODAY"), true)
	_until_look = 0.0
