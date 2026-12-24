class_name CursorNote
extends PanelContainer
## Follows the pointer: how many parts and what they cost, or why it cannot be built. With empty
## hands it says what is wrong with the thing below, or which bags leave there. Over a panel it
## says nothing.

## How long an answer to a click stays.
const SAY_SECONDS: float = 2.0
const OFFSET: Vector2 = Vector2(28.0, 24.0)
const MOST_WIDTH: float = 460.0

## The panels that are there, as `Array[Rect2]`. The note says nothing over them and keeps off them.
var panels: Callable = func() -> Array[Rect2]: return [] as Array[Rect2]

var _hand: Hand
var _words: Label
var _money: Label
var _remark: Label
var _say_left: float = 0.0


func set_up(port: Port) -> void:
	_hand = port.hand
	theme_type_variation = &"CaseTip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = Ui.column(self, 0)
	var row: HBoxContainer = Ui.row(column, 12)
	_words = Ui.label(row, "", &"CaseStrong", false)
	_money = Ui.label(row, "", &"CaseMoney", false)
	_remark = Ui.label(column, "", &"CaseSmall", false)
	visible = false
	_hand.changed.connect(_refresh)
	_hand.moved.connect(_refresh)
	_hand.answered.connect(_say)


func text() -> String:
	if not visible:
		return ""
	return " ".join([_words.text, _money.text, _remark.text]).strip_edges()


## An answer stays until the pointer has something else to say.
func _say(words: String, is_bad: bool) -> void:
	_say_left = SAY_SECONDS
	_write(words, "", "", Tokens.bad_light() if is_bad else Tokens.CREAM)


func _refresh() -> void:
	if not _hand.problem.is_empty():
		_say_left = 0.0
		_write(_hand.problem, "", "", Tokens.bad_light())
	elif _hand.is_empty() and not _hand.sight.is_empty():
		_say_left = 0.0
		_write(_hand.sight, "", "", Tokens.GO if _hand.is_sight_bad else Tokens.CREAM)
	elif _say_left > 0.0:
		return
	elif _hand.is_empty() or (_hand.count == 0 and _hand.remark.is_empty()):
		visible = false
	else:
		_write(_name(), _price(), _hand.remark, Tokens.CREAM)


## "Belt x 14", or how many parts it is that are copied.
func _name() -> String:
	if _hand.count == 0:
		return ""
	if _hand.kind.is_empty():
		return Counted.text("HAND_PARTS", _hand.count).format({"count": _hand.count})
	var name: String = tr(PartCatalog.title(_hand.kind))
	if _hand.count == 1:
		return name
	return tr("HAND_COUNT").format({"part": name, "count": _hand.count})


func _price() -> String:
	if _hand.cost == 0:
		return ""
	return Amounts.money(_hand.cost) if _hand.cost > 0 else "+" + Amounts.money(-_hand.cost)


func _write(words: String, money: String, remark: String, ink: Color) -> void:
	if words == _words.text and money == _money.text and remark == _remark.text and visible:
		return
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF
	_words.custom_minimum_size.x = 0.0
	_words.text = words
	_words.add_theme_color_override("font_color", ink)
	if _words.get_minimum_size().x > MOST_WIDTH:
		_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_words.custom_minimum_size.x = MOST_WIDTH
	_words.visible = not words.is_empty()
	_money.text = money
	_money.visible = not money.is_empty()
	_remark.text = remark
	_remark.visible = not remark.is_empty()
	visible = true
	reset_size()


func _process(delta: float) -> void:
	if not visible:
		return
	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			_refresh()
	var view: Vector2 = get_viewport_rect().size
	var at: Vector2 = view * 0.5
	if InputHints.device == InputGlyphs.Device.KEYBOARD:
		at = InputHints.pointer
	var there: Array[Rect2] = panels.call()
	var is_hidden: bool = there.any(func(place: Rect2) -> bool: return place.has_point(at))
	modulate.a = 0.0 if is_hidden else 1.0
	if not is_hidden:
		position = place_beside(at, size, view, there, _hand.is_above)


## A place beside the pointer that no panel needs: below it at the right, or the other sides one
## after the other. Where nothing is free, the one that hides least.
static func place_beside(
	at: Vector2, needed: Vector2, view: Vector2, there: Array[Rect2], starts_above: bool
) -> Vector2:
	var best: Vector2 = at
	var least: float = INF
	for side: int in 4:
		var place: Vector2 = at + OFFSET
		if side >= 2:
			place.x = at.x - OFFSET.x - needed.x
		if (side % 2 == 1) != starts_above:
			place.y = at.y - OFFSET.y - needed.y
		var wanted: Rect2 = Rect2(place.clamp(Vector2.ZERO, view - needed), needed)
		var hidden: float = 1.0e6 if wanted.has_point(at) else 0.0
		for panel: Rect2 in there:
			hidden += wanted.intersection(panel).get_area()
		if hidden < least:
			least = hidden
			best = wanted.position
	return best
