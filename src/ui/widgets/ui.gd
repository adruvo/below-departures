class_name Ui
extends RefCounted
## Short ways to put the usual controls together in code.

## Kept: a control that draws a picture itself does not hold it.
static var _icons: Dictionary[String, Texture2D] = {}


static func label(parent: Node, text: String, look: StringName, translated: bool = true) -> Label:
	var made: Label = Label.new()
	made.theme_type_variation = look
	made.text = text
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not translated:
		made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	parent.add_child(made)
	return made


## A label that breaks its text at `width`.
static func paragraph(parent: Node, text: String, look: StringName, width: float) -> Label:
	var made: Label = label(parent, text, look)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size.x = width
	return made


static func button(
	parent: Node, text: String, look: StringName, action: Callable = Callable()
) -> Button:
	var made: Button = Button.new()
	made.theme_type_variation = look
	made.text = text
	if action.is_valid():
		made.pressed.connect(action)
	parent.add_child(made)
	return made


## A button on paper that is only a picture. `words` say what it does.
static func tool(
	parent: Node, picture_name: String, words: String, action: Callable, side: float = 44.0
) -> Button:
	var made: Button = button(parent, "", &"PaperTool", action)
	made.icon = icon(picture_name)
	made.expand_icon = true
	made.tooltip_text = words
	made.custom_minimum_size = Vector2(side, side)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return made


static func row(parent: Node, gap: int = 12) -> HBoxContainer:
	var made: HBoxContainer = HBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


static func column(parent: Node, gap: int = 10) -> VBoxContainer:
	var made: VBoxContainer = VBoxContainer.new()
	made.add_theme_constant_override("separation", gap)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


static func flow(parent: Node, gap: int = 8) -> HFlowContainer:
	var made: HFlowContainer = HFlowContainer.new()
	made.add_theme_constant_override("h_separation", gap)
	made.add_theme_constant_override("v_separation", gap)
	parent.add_child(made)
	return made


static func panel(parent: Node, look: StringName) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.theme_type_variation = look
	parent.add_child(made)
	return made


static func space(parent: Node, height: float) -> void:
	var made: Control = Control.new()
	made.custom_minimum_size.y = height
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)


static func picture(parent: Node, texture: Texture2D, size: float) -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.texture = texture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.custom_minimum_size = Vector2(size, size)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(made)
	return made


static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		_icons[name] = load("res://assets/icons/%s.svg" % name)
	return _icons[name]


static func clear(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
