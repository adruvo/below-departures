class_name FinaleLines
extends Control
## What is said on the last evening, one sentence at a time, at the lower edge where it covers
## nothing. In the corner the only two things there are to do: past all of it, or back to the bag
## for whoever has looked elsewhere.

signal follow_pressed
signal skip_pressed

const WIDTH: float = 900.0
const LOW: float = 42.0
const CORNER: float = 24.0
const FADE: float = 0.5

var _plate: PanelContainer
var _words: Label
var _corner: HBoxContainer
var _follow: Button
var _skip: Button
var _changing: Tween


static func create() -> FinaleLines:
	var lines: FinaleLines = FinaleLines.new()
	lines.name = "FinaleLines"
	lines.visible = false
	return lines


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = Ui.panel(self, &"CasePanel")
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words = Ui.paragraph(_plate, "", &"CaseTitle", 200.0)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_corner = Ui.row(self, 10)
	_follow = _small("FINALE_FOLLOW", follow_pressed.emit)
	_skip = _small("FINALE_SKIP", skip_pressed.emit)
	_follow.visible = false
	_plate.modulate.a = 0.0
	_plate.minimum_size_changed.connect(_fit)
	_corner.minimum_size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()


## Nothing for "": then it is quiet.
func say(key: String) -> void:
	visible = true
	if _changing != null:
		_changing.kill()
	_changing = create_tween()
	if not key.is_empty():
		_words.text = key
		_plate.modulate.a = 0.0
		_fit()
	_changing.tween_property(_plate, "modulate:a", 0.0 if key.is_empty() else 1.0, FADE)


func words() -> String:
	return _words.text


func follow_button() -> Button:
	return _follow


func skip_button() -> Button:
	return _skip


## What can be done now: go back to the bag, or past the rest.
func offer(can_follow: bool, can_skip: bool) -> void:
	_follow.visible = can_follow
	_skip.visible = can_skip


func _small(text: String, on_press: Callable) -> Button:
	var button: Button = Ui.button(_corner, text, &"CaseButton", on_press)
	button.focus_mode = Control.FOCUS_NONE
	button.modulate.a = 0.75
	return button


func _fit() -> void:
	_plate.size = Vector2(minf(WIDTH, size.x - 40.0), 0.0)
	_plate.position = Vector2((size.x - _plate.size.x) * 0.5, size.y - _plate.size.y - LOW).round()
	_corner.size = Vector2.ZERO
	_corner.position = (size - _corner.get_combined_minimum_size() - Vector2.ONE * CORNER).round()
	if _corner.position.x < _plate.position.x + _plate.size.x + 10.0:
		_corner.position.y = CORNER
