class_name OptionCycle
extends HBoxContainer
## One of many: "< Value >". Left and right change it with the keyboard or the pad, the arrows with
## the mouse. Friendlier on a pad than a list that opens.

signal selected(index: int)

const LABEL_WIDTH: float = 240.0

var index: int = 0

var _options: PackedStringArray = PackedStringArray()
var _label: Label


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	add_theme_constant_override("separation", 6)
	_arrow("<", -1)
	_label = Ui.label(self, "", &"PaperStrong")
	_label.custom_minimum_size.x = LABEL_WIDTH
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_arrow(">", 1)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## `options` are keys of the string table or plain text.
func set_options(options: PackedStringArray, current: int) -> void:
	_options = options
	index = clampi(current, 0, maxi(options.size() - 1, 0))
	_refresh()


func current_text() -> String:
	return _label.text


func step(direction: int) -> void:
	if _options.is_empty():
		return
	index = posmod(index + direction, _options.size())
	_refresh()
	Audio.play(&"ui_click")
	selected.emit(index)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_left", true):
		step(-1)
		accept_event()
	elif event.is_action_pressed(&"ui_right", true) or event.is_action_pressed(&"ui_accept"):
		step(1)
		accept_event()


func _draw() -> void:
	if has_focus():
		draw_style_box(get_theme_stylebox(&"focus", &"PlainButton"), Rect2(Vector2.ZERO, size))


func _arrow(sign_text: String, direction: int) -> void:
	var button: Button = Ui.button(self, sign_text, &"PlainSmall", step.bind(direction))
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2.ONE * Tokens.TARGET
	button.focus_mode = Control.FOCUS_NONE


func _refresh() -> void:
	_label.text = _options[index] if index < _options.size() else ""
