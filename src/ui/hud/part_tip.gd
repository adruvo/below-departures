class_name PartTip
extends PanelContainer
## Says what a button of the build bar is for while the pointer rests on it: name, how many bags a
## minute the part takes, what it does. Always above the bar and inside the picture.

const WIDTH: float = 460.0
const GAP: float = 10.0
## The pointer has to rest this long, so that nothing flickers on the way along the bar.
const REST_SECONDS: float = 0.25

var _airport: Airport
var _words: VBoxContainer
var _button: ToolButton
var _rested: float = 0.0


func _init() -> void:
	theme_type_variation = &"TipPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words = Ui.column(self, 4)
	visible = false


func set_up(airport: Airport) -> void:
	_airport = airport


## `button` is null when the pointer left the bar.
func show_for(button: ToolButton) -> void:
	_button = button
	_rested = 0.0
	visible = false


func _process(delta: float) -> void:
	if not is_instance_valid(_button) or not _button.is_visible_in_tree():
		visible = false
		return
	_rested += delta
	if visible or _rested < REST_SECONDS:
		return
	_fill()
	reset_size()
	_place()
	visible = true


func _fill() -> void:
	Ui.clear(_words)
	Ui.label(_words, _button.title, &"PlateLabel")
	var rate: String = RateText.of_kind(_airport, _button.kind)
	if not rate.is_empty():
		Ui.label(_words, rate, &"AccentLabel", false).add_theme_font_size_override("font_size", 24)
	if not _button.text_below.is_empty():
		Ui.paragraph(_words, _button.text_below, &"TinyLabel", WIDTH)


func _place() -> void:
	var from: Rect2 = _button.get_global_rect()
	var needed: Vector2 = get_combined_minimum_size()
	var view: Vector2 = get_viewport_rect().size
	var left: float = from.get_center().x - needed.x * 0.5
	global_position = Vector2(
		clampf(left, float(Hud.EDGE), maxf(view.x - needed.x - Hud.EDGE, float(Hud.EDGE))),
		maxf(from.position.y - needed.y - GAP * 2.0, float(Hud.EDGE))
	)
