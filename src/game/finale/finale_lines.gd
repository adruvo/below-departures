class_name FinaleLines
extends Control
## What is said on the last evening, one sentence at a time, low in the picture. Beside it the way to
## the last bag: the camera goes nowhere on its own.

signal follow_pressed

const WIDTH: float = 760.0
## Where the plate lies: from the top of the picture to its bottom.
const LOW: float = 0.7
const FADE: float = 0.35

var _plate: PanelContainer
var _words: Label
var _follow: Button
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
	_plate.custom_minimum_size.x = WIDTH
	var line: HBoxContainer = Ui.row(_plate, 18)
	_words = Ui.paragraph(line, "", &"CaseTitle", 200.0)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_follow = Ui.button(line, "FINALE_FOLLOW", &"CaseButton", follow_pressed.emit)
	_follow.icon = Ui.icon("tag")
	_follow.focus_mode = Control.FOCUS_NONE
	_follow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plate.minimum_size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()


func say(key: String) -> void:
	visible = not key.is_empty()
	if not visible:
		return
	_words.text = key
	if _changing != null:
		_changing.kill()
	_words.modulate.a = 0.0
	_changing = create_tween()
	_changing.tween_property(_words, "modulate:a", 1.0, FADE)


func words() -> String:
	return _words.text


func follow_button() -> Button:
	return _follow


## There is something to follow only while the bag is on its way.
func show_bag(is_there: bool) -> void:
	_follow.visible = is_there


func _fit() -> void:
	_plate.size = Vector2(minf(WIDTH, size.x - 40.0), 0.0)
	_plate.position = (
		Vector2((size.x - _plate.size.x) * 0.5, size.y * LOW - _plate.size.y * 0.5).round()
	)
