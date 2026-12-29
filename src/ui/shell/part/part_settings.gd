class_name PartSettings
extends ScrollContainer
## What a part can be told apart from a rule: the side that goes first, how early a store lets its
## bags go, which of them a tower hands out first, and what a hold bar waits for.

signal changed
## The next press on a field of the hall says what the bar is tied to.
signal field_wanted
## The buttons need another height than before.
signal rewrapped

const STEP: Vector2 = Vector2(56.0, 48.0)
const HOUR_WIDTH: float = 110.0
## Room for the frame around a button that has the focus.
const EDGE: int = 6
## Less than this is not worth to look at.
const LEAST: float = 120.0

var _port: Port
var _part: PartNow
var _width: float
var _is_short: bool = false
var _is_picking: bool = false
var _column: VBoxContainer = VBoxContainer.new()


## `is_short` leaves the explanations out.
static func create(port: Port, part: PartNow, width: float, is_short: bool) -> PartSettings:
	var settings: PartSettings = PartSettings.new()
	settings._port = port
	settings._part = part
	settings._width = width - 2.0 * EDGE
	settings._is_short = is_short
	settings._lay_out()
	settings._build()
	settings.visible = settings.is_needed()
	return settings


func is_needed() -> bool:
	return _column.get_child_count() > 0


## The height it may take. More can be scrolled.
func fit(most: float) -> void:
	var needed: float = _column.get_combined_minimum_size().y + 2.0 * EDGE
	fit_scroll(self, needed, maxf(most, LEAST))


## Takes the bar away where all can be seen. Left to itself it comes for a moment, makes the lines
## narrower and so higher, and goes again without end.
static func fit_scroll(scroll: ScrollContainer, needed: float, most: float) -> void:
	var has_bar: bool = needed > most
	scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
		if has_bar
		else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	)
	scroll.custom_minimum_size.y = minf(needed, most)


func height() -> float:
	return custom_minimum_size.y


func lead_button(seconds: int) -> Button:
	for button: Button in find_children("*", "Button", true, false):
		if button.text == lead_text(seconds):
			return button
	return null


## The choice of what a bar waits for, or of how many bags or how warm a fuse.
func hold_button(hold: HoldNow, is_amount: bool) -> Button:
	var wanted: String = "%d%%" % hold.number if hold.by == HoldNow.FUSE else str(hold.number)
	for button: Button in find_children("*", "Button", true, false):
		if button.text == (wanted if is_amount else HoldNow.TITLES[hold.by]):
			return button
	return null


## The next press in the hall is the answer: the label says so.
func ask_for_field() -> void:
	_is_picking = true
	Ui.clear(_column)
	_build()


func _lay_out() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, EDGE)
	add_child(margin)
	_column.add_theme_constant_override("separation", 8 if _is_short else Tokens.GAP)
	margin.add_child(_column)
	_column.minimum_size_changed.connect(rewrapped.emit)


func _explain(text: String) -> void:
	if not _is_short:
		Ui.paragraph(_column, text, &"PaperNote", _width)


func _build() -> void:
	if not _part.sides.is_empty():
		_add_sides()
	if _part.hold != null:
		_add_hold()
	if (
		_part.order != null
		and (_port.read.parts.knows(&"keep_order") or _part.order.by != &"as_they_came")
	):
		_add_order()
	if _part.lead >= 0:
		_add_lead()


func _add_sides() -> void:
	Ui.label(_column, _part.sides_title, &"PaperLead")
	var row: HFlowContainer = Ui.flow(_column, 10)
	for side: String in _part.sides:
		var action: Callable = func() -> StringName: return _port.orders.set_first(_part.cell, side)
		_choice(row, _part.sides[side], side == _part.first, action)


func _add_lead() -> void:
	Ui.label(_column, "LEAD_TITLE", &"PaperLead")
	_explain("LEAD_TEXT")
	var row: HFlowContainer = Ui.flow(_column, 10)
	for seconds: int in Lead.SECONDS:
		var action: Callable = func() -> StringName:
			return _port.orders.set_lead(_part.cell, seconds)
		_literal(_choice(row, lead_text(seconds), seconds == _part.lead, action))


func _add_order() -> void:
	Ui.label(_column, TowerOrder.TITLE, &"PaperLead")
	_explain(TowerOrder.HINT)
	var kinds: PackedStringArray = _port.read.parts.kinds()
	var now: TowerOrder = _part.order
	if not now.kind.is_empty() and not kinds.has(now.kind):
		kinds.append(now.kind)
	var row: HFlowContainer = Ui.flow(_column, 10)
	for by: StringName in TowerOrder.TITLES:
		var kind: String = now.kind if not now.kind.is_empty() or kinds.is_empty() else kinds[0]
		if not kind.is_empty():
			_choice(row, TowerOrder.TITLES[by], by == now.by, _set_order.bind(by, kind))
	if now.by == TowerOrder.ANY:
		return
	var bags: HFlowContainer = Ui.flow(_column, 10)
	for kind: String in kinds:
		var words: String = RuleText.KIND_KEYS[kind]
		_choice(bags, words, kind == now.kind, _set_order.bind(now.by, kind))


func _set_order(by: StringName, kind: String) -> StringName:
	return _port.orders.set_order(_part.cell, TowerOrder.of(by, kind))


func _add_hold() -> void:
	var now: HoldNow = HoldNow.tied_to(_part.cell) if _is_picking else _part.hold
	Ui.label(_column, HoldNow.TITLE, &"PaperLead")
	var row: HFlowContainer = Ui.flow(_column, 10)
	for by: StringName in HoldNow.TITLES:
		if by == HoldNow.FUSE and not _port.read.parts.knows(HoldNow.WATCHES) and now.by != by:
			continue
		if by == HoldNow.FIELD:
			var tie: Button = _button(row, HoldNow.TITLES[by], by == now.by)
			tie.pressed.connect(field_wanted.emit)
		else:
			var first: int = _port.read.parts.hold_begins_with(by)
			_choice(row, HoldNow.TITLES[by], by == now.by, _set_hold.bind(by, first))
	if _is_picking:
		Ui.paragraph(_column, "HOLD_PICK", &"PaperStrong", _width)
		return
	match now.by:
		HoldNow.BAGS:
			_add_amounts(HoldNow.COUNTS, func(count: int) -> String: return str(count))
		HoldNow.GATE:
			var gates: PackedInt32Array = range(_port.read.parts.gate_count())
			_add_amounts(gates, _port.read.gates.name_of)
		HoldNow.FUSE:
			_add_amounts(HoldNow.WARMTHS, func(warm: int) -> String: return "%d%%" % warm)
		HoldNow.HOUR:
			_add_hour()
		HoldNow.FIELD:
			Ui.button(_column, "HOLD_OTHER_FIELD", &"PlainButton", field_wanted.emit)
	_literal(Ui.paragraph(_column, _port.read.parts.sentence_of(now), &"PaperStrong", _width))
	_explain(HoldNow.HINT)


func _add_amounts(amounts: PackedInt32Array, words: Callable) -> void:
	var now: HoldNow = _part.hold
	var row: HFlowContainer = Ui.flow(_column, 10)
	for amount: int in amounts:
		var text: String = words.call(amount)
		var action: Callable = _set_hold.bind(now.by, amount)
		var button: Button = _choice(row, text, amount == now.number, action)
		button.custom_minimum_size = STEP
		_literal(button)


## Half an hour of the airport earlier or later.
func _add_hour() -> void:
	var now: int = _part.hold.number
	var last: int = _port.read.parts.last_hour()
	var row: HBoxContainer = Ui.row(_column, 10)
	for step: int in [-HoldNow.HOUR_STEP, HoldNow.HOUR_STEP]:
		if step > 0:
			var hour: Label = Ui.label(row, _port.read.parts.hour_text(now), &"PaperNumber", false)
			hour.custom_minimum_size.x = HOUR_WIDTH
			hour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var wanted: int = clampi(now + step, 0, last)
		var name_of_step: String = "HOLD_EARLIER" if step < 0 else "HOLD_LATER"
		var button: Button = _button(row, name_of_step, false)
		button.toggle_mode = false
		button.disabled = wanted == now
		button.pressed.connect(_tell.bind(_set_hold.bind(HoldNow.HOUR, wanted)))


func _set_hold(by: StringName, amount: int) -> StringName:
	return _port.orders.set_hold(_part.cell, HoldNow.of(by, amount))


func _choice(row: Control, text: String, is_chosen: bool, action: Callable) -> Button:
	var button: Button = _button(row, text, is_chosen)
	button.pressed.connect(_tell.bind(action))
	return button


func _button(row: Control, text: String, is_chosen: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	# Built anew after every press: the name brings the focus back.
	button.name = "Set_%d_%s" % [_column.get_child_count(), text.validate_node_name()]
	button.theme_type_variation = &"PlainButton"
	button.custom_minimum_size.y = Tokens.TARGET
	button.toggle_mode = true
	button.set_pressed_no_signal(is_chosen)
	row.add_child(button)
	return button


## `action` gives the order and returns why not, or nothing.
func _tell(action: Callable) -> void:
	var refusal: StringName = action.call()
	Audio.play(&"rule" if refusal.is_empty() else &"ui_error")
	changed.emit()


static func _literal(item: Control) -> void:
	item.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


static func lead_text(seconds: int) -> String:
	return "%d s" % seconds
