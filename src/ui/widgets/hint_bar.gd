class_name HintBar
extends HBoxContainer
## Row of input hints ("Enter Select", "A Select") that follows the last used device.

## On what the words stand.
var look: StringName = &"CaseSmall"

var _actions: Array[StringName] = []
var _labels: Array[String] = []


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild()


## actions and labels are parallel lists; labels are translation keys.
func set_hints(actions: Array[StringName], labels: Array[String]) -> void:
	_actions = actions
	_labels = labels
	if is_inside_tree():
		_rebuild()


## Glyph texts currently shown, in order. Used by tests.
func shown_glyphs() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for index: int in _actions.size():
		var glyph: String = InputHints.glyph(_actions[index])
		if not glyph.is_empty():
			result.append(glyph)
	return result


## The marks follow the device in use by themselves.
func _rebuild() -> void:
	Ui.clear(self)
	for index: int in mini(_actions.size(), _labels.size()):
		add_child(KeyMark.create(_actions[index], false, 32.0))
		var text: Label = Ui.label(self, _labels[index], look)
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var gap: Control = Control.new()
		gap.custom_minimum_size.x = 12.0
		add_child(gap)
