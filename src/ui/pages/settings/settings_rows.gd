class_name SettingsRows
extends VBoxContainer
## The lines of a sheet of settings: words at the left, something to change at the right.

## Somebody came to the line with this title, with the keys or with the mouse.
signal looked_at(title: String)

const HEIGHT: float = 58.0
const SLIDER: Vector2 = Vector2(360.0, 44.0)
const NUMBER: float = 84.0

## The first thing that can be changed.
var first: Control


func _init() -> void:
	add_theme_constant_override("separation", 0)


func add(title: String, control: Control) -> void:
	var row: HBoxContainer = Ui.row(Ui.panel(self, &"PaperRow"), 20)
	row.custom_minimum_size.y = HEIGHT
	var words: Label = Ui.paragraph(row, title, &"PaperBody", 160.0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	control.focus_entered.connect(looked_at.emit.bind(title))
	row.get_parent_control().mouse_entered.connect(looked_at.emit.bind(title))
	if first == null and control.focus_mode == Control.FOCUS_ALL:
		first = control


func slider(
	title: String, value: float, setter: Callable, least: float = 0.0, most: float = 1.0
) -> void:
	var holder: HBoxContainer = HBoxContainer.new()
	holder.add_theme_constant_override("separation", 16)
	var bar: HSlider = HSlider.new()
	bar.min_value = least
	bar.max_value = most
	bar.step = 0.05
	bar.value = value
	bar.custom_minimum_size = SLIDER
	bar.name = title
	bar.accessibility_name = title
	holder.add_child(bar)
	var number: Label = Ui.label(holder, _percent(value), &"PaperNumber", false)
	number.custom_minimum_size.x = NUMBER
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.value_changed.connect(
		func(new_value: float) -> void:
			number.text = _percent(new_value)
			setter.call(new_value)
			Audio.play(&"ui_hover")
	)
	add(title, holder)
	if first == null:
		first = bar


## On and off are written beside it: the colour is never the only sign.
func switch(title: String, is_on: bool, setter: Callable) -> SwitchLine:
	var line: SwitchLine = SwitchLine.create(word(is_on), is_on)
	line.turn_round()
	line.name = title
	line.accessibility_name = title
	line.toggled.connect(
		func(is_now_on: bool) -> void:
			line.text = word(is_now_on)
			setter.call(is_now_on)
	)
	add(title, line)
	return line


func cycle(
	title: String, options: PackedStringArray, current: int, action: Callable
) -> OptionCycle:
	var choice: OptionCycle = OptionCycle.new()
	choice.set_options(options, current)
	choice.name = title
	choice.accessibility_name = title
	choice.selected.connect(action)
	add(title, choice)
	return choice


static func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


static func word(is_on: bool) -> String:
	return "SETTINGS_ON" if is_on else "SETTINGS_OFF"
