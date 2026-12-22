class_name BuildBar
extends PanelContainer
## All tools in a row at the bottom. Parts that are still locked are not there.

signal blueprints_pressed
signal overlay_pressed(mode: FlowOverlay.Mode)
signal floor_pressed

const KEYS: String = "123456789"
## More parts than this only fit side by side when they are narrow.
const MANY: int = 12

var _tool: BuildTool
var _airport: Airport
var _parts: HBoxContainer
var _buttons: Dictionary[String, ToolButton] = {}
var _tools: Dictionary[String, ToolButton] = {}
var _modes: Dictionary[int, ToolButton] = {}
var _overlays: Dictionary[FlowOverlay.Mode, ToolButton] = {}
var _undo: ToolButton
var _redo: ToolButton
var _known: Array = []
## What the keyboard or the pad does on its own, by button.
var _actions: Dictionary[ToolButton, StringName] = {}


func set_up(airport: Airport, tool: BuildTool) -> void:
	_airport = airport
	_tool = tool
	theme_type_variation = &"BoardPanel"
	var row: HBoxContainer = Ui.row(self, 20)
	_parts = Ui.row(row, 6)
	var tools: HBoxContainer = Ui.row(row, 6)
	_modes[BuildTool.Mode.ERASE] = _add(tools, "erase", "TOOL_ERASE", &"remove", _on_erase)
	_modes[BuildTool.Mode.COPY] = _add(tools, "copy", "TOOL_COPY", &"copy_area", _on_copy)
	_add(tools, "blueprint", "TOOL_BLUEPRINTS", &"", blueprints_pressed.emit).toggle_mode = false
	_undo = _add(tools, "undo", "TOOL_UNDO", &"undo", tool.undo)
	_redo = _add(tools, "redo", "TOOL_REDO", &"redo", tool.redo)
	_undo.toggle_mode = false
	_redo.toggle_mode = false
	_add_overlay(tools, FlowOverlay.Mode.HEAT, "heat", &"show_heat")
	_add_overlay(tools, FlowOverlay.Mode.LATE, "late", &"show_late")
	if airport.floors > 1:
		_add(tools, "floors", "TOOL_FLOORS", &"show_floor", floor_pressed.emit)
	tool.changed.connect(_refresh_tool)
	Events.input_device_changed.connect(_on_device_changed)
	refresh()
	_show_keys()


## After money or unlocked parts changed.
func refresh() -> void:
	var books: Dictionary = _airport.sim.books()
	var open: Array = Fields.list(books, "parts")
	if open != _known:
		_known = open
		list_parts(open)
		_show_keys()
	for kind: String in _buttons:
		_buttons[kind].show_purse(Fields.whole(books, "money"))
		_buttons[kind].show_left(_airport.sim.left_of(PartCatalog.index_of(kind)))
	_undo.disabled = not _airport.sim.can_undo()
	_redo.disabled = not _airport.sim.can_redo()
	_refresh_tool()


func show_overlay(mode: FlowOverlay.Mode) -> void:
	for other: FlowOverlay.Mode in _overlays:
		_overlays[other].set_pressed_no_signal(other == mode)


## Pressed while the upper floor is on show.
func show_floor(floor: int) -> void:
	_tools["floors"].set_pressed_no_signal(floor > 0)


## The button of a part, null while it is locked. Hints point at it.
func button_of(kind: String) -> ToolButton:
	return _buttons.get(kind)


## The button of a tool that is not a part, by the name of its icon.
func button_of_tool(icon_name: String) -> ToolButton:
	return _tools[icon_name]


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event
	if not key.pressed or key.echo or key.is_command_or_control_pressed():
		return
	var number: int = key.physical_keycode - KEY_1
	if number >= 0 and number < _buttons.size() and number < KEYS.length():
		var kind: String = _buttons.keys()[number]
		_take(kind)
		get_viewport().set_input_as_handled()


## Shows these parts, in the order of the catalog.
func list_parts(open: Array) -> void:
	Ui.clear(_parts)
	_buttons.clear()
	var width: float = ToolButton.NARROW if open.size() > MANY else ToolButton.WIDTH
	for kind: String in PartCatalog.kinds():
		if not open.has(kind):
			continue
		var tip: String = (
			"%s\n%s" % [tr(PartCatalog.title(kind)), tr(PartCatalog.explanation(kind))]
		)
		var button: ToolButton = ToolButton.create(
			PartCatalog.sign(kind), tip, PartCatalog.cost(kind), width
		)
		button.pressed.connect(_take.bind(kind))
		_parts.add_child(button)
		_buttons[kind] = button


## Keys or buttons. A pad takes parts from its ring, so there they have none.
func _show_keys() -> void:
	var is_keyboard: bool = InputHints.device == InputGlyphs.Device.KEYBOARD
	var index: int = 0
	for kind: String in _buttons:
		_buttons[kind].show_key(KEYS[index] if is_keyboard and index < KEYS.length() else "")
		index += 1
	for button: ToolButton in _actions:
		button.show_action(_actions[button])


func _on_device_changed(_device: int) -> void:
	_show_keys()


func _add(
	parent: Control, icon_name: String, tip: String, action: StringName, on_press: Callable
) -> ToolButton:
	var button: ToolButton = ToolButton.create(Ui.icon(icon_name), tip, 0, ToolButton.NARROW)
	_actions[button] = action
	button.pressed.connect(on_press)
	parent.add_child(button)
	_tools[icon_name] = button
	return button


func _add_overlay(
	parent: Control, mode: FlowOverlay.Mode, icon_name: String, action: StringName
) -> void:
	_overlays[mode] = _add(
		parent, icon_name, "TOOL_" + icon_name.to_upper(), action, overlay_pressed.emit.bind(mode)
	)


func _take(kind: String) -> void:
	if _tool.kind == kind:
		_tool.put_away()
	else:
		_tool.take_part(kind)


func _on_erase() -> void:
	if _tool.mode == BuildTool.Mode.ERASE:
		_tool.put_away()
	else:
		_tool.take_eraser()


func _on_copy() -> void:
	if _tool.mode == BuildTool.Mode.COPY:
		_tool.put_away()
	else:
		_tool.take_copier()


func _refresh_tool() -> void:
	for kind: String in _buttons:
		_buttons[kind].set_pressed_no_signal(_tool.kind == kind)
	for mode: int in _modes:
		_modes[mode].set_pressed_no_signal(_tool.mode == mode)
