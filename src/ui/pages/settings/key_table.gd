class_name KeyTable
extends VBoxContainer
## Every action with the key or the button that does it. A press asks for another one.

const KEY_WIDTH: float = 190.0
const ROW: float = 52.0
const GAP: int = 36

var _wanted: StringName = &""
var _buttons: Dictionary[StringName, Button] = {}


func _ready() -> void:
	add_theme_constant_override("separation", Tokens.GAP)
	var columns: GridContainer = GridContainer.new()
	columns.columns = 2
	columns.add_theme_constant_override("h_separation", GAP)
	columns.add_theme_constant_override("v_separation", 0)
	add_child(columns)
	var later: Dictionary[StringName, String] = ToolCase.later_parts(PartCatalog.kinds())
	for action: StringName in Settings.REMAPPABLE_ACTIONS:
		if later.has(action):
			_add(columns, action, later[action])
		elif not String(action).begins_with("part_"):
			_add(columns, action, "ACTION_" + String(action).to_upper())
	var again: Button = Ui.button(self, "SETTINGS_RESET_CONTROLS", &"PlainSmall", _on_reset)
	again.size_flags_horizontal = Control.SIZE_SHRINK_END
	Events.input_device_changed.connect(_on_device_changed)
	_refresh()


func is_listening() -> bool:
	return not _wanted.is_empty()


func button_of(action: StringName) -> Button:
	return _buttons[action]


func _add(parent: Control, action: StringName, title: String) -> void:
	var line: PanelContainer = Ui.panel(parent, &"PaperRow")
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row: HBoxContainer = Ui.row(line, 10)
	row.custom_minimum_size.y = ROW
	var words: Label = Ui.paragraph(row, title, &"PaperSmall", 100.0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var button: Button = Ui.button(row, "", &"PlainSmall", _on_pressed.bind(action))
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2(KEY_WIDTH, Tokens.TARGET)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.clip_text = true
	_buttons[action] = button


func _input(event: InputEvent) -> void:
	if not is_listening() or not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event as InputEventKey
	if key == null and not event is InputEventJoypadButton:
		return
	if key != null and key.keycode == KEY_CTRL:
		# The first half of a combination.
		return
	get_viewport().set_input_as_handled()
	var action: StringName = _wanted
	_wanted = &""
	if not event.is_action(&"ui_cancel"):
		Settings.rebind(action, _bare(event))
		Audio.play(&"ui_confirm")
	_refresh()


func _refresh() -> void:
	for action: StringName in _buttons:
		var button: Button = _buttons[action]
		Ui.clear(button)
		if action == _wanted:
			button.text = tr("SETTINGS_PRESS_KEY")
			continue
		var event: InputEvent = InputGlyphs.action_event(action, InputHints.device)
		if event == null or not InputGlyphs.has_picture(event):
			button.text = InputGlyphs.event_text(event) if event != null else "-"
			continue
		button.text = ""
		var middle: CenterContainer = CenterContainer.new()
		middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(middle)
		middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		middle.add_child(PadGlyph.create(event, InputHints.family))


func _on_pressed(action: StringName) -> void:
	_wanted = action
	_refresh()


func _on_device_changed(_device: int) -> void:
	if not is_listening():
		_refresh()


func _on_reset() -> void:
	Settings.reset_bindings()
	_refresh()
	Events.toast_requested.emit("TOAST_CONTROLS_RESET")


## Copy with only what identifies the binding, so that the file stays small.
static func _bare(event: InputEvent) -> InputEvent:
	var source: InputEventKey = event as InputEventKey
	if source != null:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = source.physical_keycode
		if key.physical_keycode == KEY_NONE:
			key.keycode = source.keycode
		key.ctrl_pressed = source.ctrl_pressed
		return key
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = (event as InputEventJoypadButton).button_index
	return pad
