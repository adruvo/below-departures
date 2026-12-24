class_name KeyMark
extends MarginContainer
## The key or the button of the pad for an action. It follows the device in the hands of the player
## and what is bound, by itself.

var _action: StringName
var _is_on_paper: bool
var _height: float


static func create(action: StringName, is_on_paper: bool, height: float = 30.0) -> KeyMark:
	var mark: KeyMark = KeyMark.new()
	mark._action = action
	mark._is_on_paper = is_on_paper
	mark._height = height
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return mark


func _ready() -> void:
	Events.input_device_changed.connect(func(_device: int) -> void: refresh())
	Events.setting_changed.connect(
		func(key: StringName) -> void:
			if key == &"input_bindings" or key == &"":
				refresh()
	)
	refresh()


func refresh() -> void:
	Ui.clear(self)
	var event: InputEvent = InputGlyphs.action_event(_action, InputHints.device)
	visible = event != null
	if event == null:
		return
	if InputGlyphs.has_picture(event):
		add_child(PadGlyph.create(event, InputHints.family, _height))
		return
	var cap: PanelContainer = Ui.panel(
		self, &"KeyOnPaperPanel" if _is_on_paper else &"KeyOnCasePanel"
	)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.custom_minimum_size.x = _height
	var text: Label = Ui.label(
		cap, InputGlyphs.event_text(event), &"KeyOnPaper" if _is_on_paper else &"KeyOnCase", false
	)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
