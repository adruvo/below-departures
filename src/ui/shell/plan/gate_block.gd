class_name GateBlock
extends Button
## A flight on the gate plan. It keeps its time and can only go up and down, from gate to gate.

const FONT_SIZE: int = 26
const TIGHT_FONT: int = 20
const SPACE: float = 18.0
const FRAME: int = 4

var flight: FlightNow
## The gate it lies on, or is held over.
var gate: int = 0
var is_lifted: bool = false:
	set(value):
		is_lifted = value
		z_index = 1 if value else 0
		_paint()
## It cannot stay where it is held.
var is_wrong: bool = false:
	set(value):
		if value != is_wrong:
			is_wrong = value
			_paint()
var typed: String = "":
	set(value):
		typed = value
		queue_redraw()

var _way: Tween
var _goal: float = 0.0


static func create(new_flight: FlightNow) -> GateBlock:
	var block: GateBlock = GateBlock.new()
	block.flight = new_flight
	block.gate = new_flight.gate
	block.theme_type_variation = &"TagButton"
	block.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	block._paint()
	return block


func is_free() -> bool:
	return flight.fixed.is_empty()


func glide_to(height: float) -> void:
	if Juice.reduced_motion or not is_visible_in_tree() or is_equal_approx(position.y, height):
		_stop_at(height)
		return
	if _way != null:
		_way.kill()
	_goal = height
	_way = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_way.tween_property(self, "position:y", height, Tokens.DRAWER_TIME)


## At once, but a block that is on its way there may finish it.
func rest_at(height: float) -> void:
	var is_on_its_way: bool = _way != null and _way.is_running()
	if not is_on_its_way or not is_equal_approx(_goal, height):
		_stop_at(height)


func _stop_at(height: float) -> void:
	if _way != null:
		_way.kill()
	position.y = height


func _get_tooltip(_at_position: Vector2) -> String:
	var words: String = (
		tr("GATE_BLOCK_TIP_HOME" if flight.is_homeward() else "GATE_BLOCK_TIP")
		. format({"to": flight.to, "from": flight.opens_text, "until": flight.closes_text})
	)
	return words if is_free() else "%s\n%s" % [words, tr(Orders.words(flight.fixed))]


func _paint() -> void:
	var face: StyleBoxFlat = MaterialStyles.box(flight.color, Tokens.RADIUS_TAG)
	face.shadow_color = Tokens.SHADOW
	face.shadow_size = 12 if is_lifted else 5
	face.shadow_offset = Vector2(0.0, 6.0 if is_lifted else 2.0)
	if is_wrong:
		face.set_border_width_all(FRAME)
		face.border_color = Tokens.ALARM
		face.set_expand_margin_all(FRAME)
	var lit: StyleBoxFlat = face.duplicate()
	lit.bg_color = flight.color.lightened(0.12)
	for state: String in ["normal", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, face)
	add_theme_stylebox_override("hover", lit)
	accessibility_name = "%s, %s" % [flight.id, flight.gate_text()]
	mouse_default_cursor_shape = CURSOR_DRAG if is_free() else CURSOR_ARROW
	queue_redraw()


func _draw() -> void:
	var font_size: int = FONT_SIZE
	if size.x < FlightBadge.width_of(self, flight, FONT_SIZE) + 12.0 or size.y < 40.0:
		font_size = TIGHT_FONT
	var width: float = FlightBadge.width_of(self, flight, font_size)
	var is_tight: bool = size.x < width + SPACE * 2.0
	var place: Rect2 = Rect2(Vector2(0.0 if is_tight else SPACE - 8.0, 0.0), size)
	FlightBadge.draw_code(self, place, flight, font_size, is_tight)
	if not typed.is_empty():
		var font: Font = get_theme_font(&"font", &"TagCode")
		var at: Vector2 = Vector2(0.0, size.y * 0.5 + 9.0)
		draw_string(
			font, at, typed + "_", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10.0, FONT_SIZE, flight.ink
		)
	if flight.has_fault and not is_lifted:
		draw_texture_rect(Ui.icon("warning"), Rect2(size.x - 24.0, 3.0, 21.0, 21.0), false)
