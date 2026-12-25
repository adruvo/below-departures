class_name HintCard
extends PanelContainer
## A note from the day shift: one sentence for a new player. It lies beside the thing it speaks
## about, never on it, and a dotted arrow leads there.

signal dismissed

const WIDTH: float = 410.0
## A hint that waits for nothing leaves on its own after this.
const LIFETIME: float = 14.0
const TILT: float = -0.5
const DOT: float = 6.5
const DOT_STEP: float = 19.0
const GLOW: Color = Color(1.35, 1.2, 0.75)

## The field it speaks about, NOWHERE when it is a control or nothing.
var cell: Vector2i = Floors.NOWHERE

var _text: Label
var _keys: HBoxContainer
var _dots: Control = Control.new()
var _done: Button
var _pointing_at: Control
var _age: float = 0.0
var _waits: bool = false
var _step: int = 0
var _steps: int = 0


func _init() -> void:
	theme_type_variation = &"PaperPanel"
	rotation_degrees = TILT
	var page: VBoxContainer = Ui.column(self, 8)
	var head: HBoxContainer = Ui.row(page)
	Ui.label(head, "HINT_FROM", &"PaperNote").size_flags_horizontal = SIZE_EXPAND_FILL
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	head.add_child(_dots)
	_text = Ui.paragraph(page, "", &"PaperLead", WIDTH)
	_keys = Ui.row(page)
	_keys.visible = false
	_done = Ui.button(page, "HINT_GOT_IT", &"PlainButton", dismissed.emit)
	_done.size_flags_horizontal = Control.SIZE_SHRINK_END
	_done.focus_mode = Control.FOCUS_NONE
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	visible = false


## `text` is a key of the string table. A hint that waits for something to happen has no button.
func show_hint(text: String, target: Control = null, waits: bool = true) -> void:
	_text.text = text
	_waits = waits
	_done.visible = not waits
	cell = Floors.NOWHERE
	_steps = 0
	_dots.visible = false
	show_key(&"")
	point_at(target)
	_age = 0.0
	visible = true
	reset_size()
	Juice.fade_in(self, Tokens.CALM_TIME if Juice.reduced_motion else Tokens.PAPER_TIME)
	Audio.play(&"hint")


## The same for one of some steps: a row of dots says how far they are.
func show_step(text: String, step: int, steps: int, target: Control = null) -> void:
	show_hint(text, target)
	_step = step
	_steps = steps
	_dots.visible = true
	_dots.custom_minimum_size = Vector2(steps * DOT_STEP, DOT * 2.0)
	_dots.queue_redraw()


## The key or the button that does what the note asks for.
func show_key(action: StringName) -> void:
	Ui.clear(_keys)
	_keys.visible = not action.is_empty()
	if _keys.visible:
		_keys.add_child(KeyMark.create(action, true, 40.0))
	reset_size()


func hide_hint() -> void:
	visible = false
	cell = Floors.NOWHERE
	_let_go()


func point_at(target: Control) -> void:
	if target != _pointing_at:
		_let_go()
		_pointing_at = target


## The control it speaks about, null when there is none to be seen.
func target() -> Control:
	if is_instance_valid(_pointing_at) and _pointing_at.is_visible_in_tree():
		return _pointing_at
	return null


func done_button() -> Button:
	return _done


func current() -> String:
	return _text.text if visible else ""


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if not _waits and _age > LIFETIME:
		dismissed.emit()
		return
	if is_instance_valid(_pointing_at):
		var beat: float = 1.0 if Juice.reduced_motion else 0.5 + 0.5 * sin(_age * 5.0)
		_pointing_at.self_modulate = Color.WHITE.lerp(GLOW, beat)


func _let_go() -> void:
	if is_instance_valid(_pointing_at):
		_pointing_at.self_modulate = Color.WHITE
	_pointing_at = null


func _draw_dots() -> void:
	for index: int in _steps:
		var at: Vector2 = Vector2((index + 0.5) * DOT_STEP, _dots.size.y * 0.5)
		var is_done: bool = index < _step
		var color: Color = Tokens.INK if is_done else Tokens.PAPER_LINE
		_dots.draw_circle(at, DOT, color, true, -1.0, true)
