class_name PurseTag
extends BaseButton
## The label of the airport's purse: money, stamps and how many contracts are on target. A press
## opens the contracts.

const HEIGHT: float = 56.0
const HOLE: Vector2 = Vector2(20.0, 28.0)
const ICON: float = 26.0
const COUNT_SECONDS: float = 0.45
## From the money to the stamps, and on to the contracts.
const STEP: float = 20.0
## The line below the money: how much of what the player saves for is there.
const SAVED_TOP: float = 44.0
const SAVED_HEIGHT: float = 5.0

var _port: Port
var _money: float = -1.0
var _tween: Tween
var _is_short: bool = false
var _paper: StyleBox
var _lit: StyleBox


func set_up(port: Port) -> void:
	_port = port
	tooltip_text = "TOOL_CONTRACTS"
	focus_mode = Control.FOCUS_NONE
	_paper = _tag(Tokens.PAPER_HIGH)
	_lit = _tag(Color.WHITE)
	pressed.connect(port.open.bind(&"contracts"))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	port.read.changed.connect(_on_changed)
	_on_changed(AirportReader.TILL)


## Only money and stamps, where there is little room.
func set_short(is_short: bool) -> void:
	if is_short != _is_short:
		_is_short = is_short
		_fit()


func contracts_text() -> String:
	var till: TillNow = _port.read.till
	return "%d/%d" % [till.met, till.goal]


## "Used tower: $1,240 of $3,500", "" when the player saves for nothing.
func saving_text() -> String:
	var till: TillNow = _port.read.till
	if till.saving.is_empty():
		return ""
	var words: Dictionary = {
		"work": till.saving,
		"money": Amounts.money(mini(till.money, till.saving_cost)),
		"cost": Amounts.money(till.saving_cost),
	}
	return tr("TILL_SAVING").format(words)


func _on_changed(what: StringName) -> void:
	if what != AirportReader.TILL:
		return
	var till: TillNow = _port.read.till
	accessibility_name = "%s, %d" % [Amounts.money(till.money), till.stamps]
	tooltip_text = saving_text() if not till.saving.is_empty() else tr("TOOL_CONTRACTS")
	if _tween != null:
		_tween.kill()
	if _money < 0.0 or not is_inside_tree() or Juice.reduced_motion:
		_show_money(till.money)
	else:
		_tween = create_tween()
		_tween.tween_method(_show_money, _money, float(till.money), COUNT_SECONDS)
	_fit()


func _show_money(amount: float) -> void:
	_money = amount
	queue_redraw()


## As wide as the money that will be there, so that the tag does not breathe while it counts.
func _fit() -> void:
	var till: TillNow = _port.read.till
	var width: float = 44.0 + _width(Amounts.money(till.money), 30) + STEP
	width += ICON + 8.0 + _width(str(till.stamps), 26)
	if not _is_short:
		width += STEP + ICON + 6.0 + _width(contracts_text(), 22)
	custom_minimum_size = Vector2(ceilf(width + 18.0), HEIGHT)
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	draw_style_box(_lit if is_hovered() else _paper, Rect2(Vector2.ZERO, size))
	draw_circle(HOLE, 11.0, Tokens.KRAFT, true, -1.0, true)
	draw_circle(HOLE, 6.0, Tokens.INK, true, -1.0, true)
	var till: TillNow = _port.read.till
	var x: float = 42.0
	_write(Vector2(x, 38.0), Amounts.money(roundi(_money)), 30, Tokens.INK)
	_draw_saved(x, _width(Amounts.money(till.money), 30))
	x += _width(Amounts.money(till.money), 30) + STEP
	draw_texture_rect(Ui.icon("stamp"), Rect2(x, 15.0, ICON, ICON), false)
	_write(Vector2(x + ICON + 8.0, 37.0), str(till.stamps), 26, Tokens.INK)
	if _is_short:
		return
	x += ICON + 8.0 + _width(str(till.stamps), 26) + STEP
	draw_texture_rect(Ui.icon("contract"), Rect2(x, 15.0, ICON, ICON), false, Tokens.INK_SOFT)
	_write(Vector2(x + ICON + 6.0, 36.0), contracts_text(), 22, Tokens.INK_SOFT)


func _draw_saved(left: float, width: float) -> void:
	var till: TillNow = _port.read.till
	if till.saving.is_empty():
		return
	var whole: Rect2 = Rect2(left, SAVED_TOP, width, SAVED_HEIGHT)
	draw_rect(whole, Tokens.PAPER_LINE)
	whole.size.x *= clampf(_money / maxf(till.saving_cost, 1.0), 0.0, 1.0)
	draw_rect(whole, Tokens.good() if till.has_saved_up() else Tokens.KRAFT)


func _write(at: Vector2, text: String, font_size: int, ink: Color) -> void:
	draw_string(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


func _width(text: String, font_size: int) -> float:
	return _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _font() -> Font:
	return get_theme_font(&"font", &"PaperNumber")


static func _tag(top: Color) -> StyleBox:
	var box: StyleBoxFlat = MaterialStyles.box(Tokens.PAPER, 6)
	box.corner_radius_top_left = 28
	box.corner_radius_bottom_left = 28
	box.shadow_color = Tokens.SHADOW
	box.shadow_size = 8
	box.shadow_offset = Vector2(0.0, 3.0)
	return Surface.create(box, top, Tokens.PAPER_LOW.lerp(Tokens.PAPER, 0.5))
