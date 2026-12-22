class_name CursorLabel
extends PanelContainer
## Follows the pointer while something is planned: price, or why it cannot be built.

const OFFSET: Vector2 = Vector2(28.0, 24.0)

var _tool: BuildTool
var _label: Label


func set_up(tool: BuildTool) -> void:
	_tool = tool
	theme_type_variation = &"BoardPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Ui.label(self, "", &"PlateLabel", false)
	visible = false
	tool.changed.connect(_refresh)


func _refresh() -> void:
	visible = not _tool.plan.is_empty() and (_tool.cost != 0 or not _tool.problem.is_empty())
	if _tool.problem.is_empty():
		_label.text = Ui.money(-_tool.cost) if _tool.cost > 0 else "+" + Ui.money(-_tool.cost)
	else:
		_label.text = tr("ERROR_" + _tool.problem.to_upper())
	_label.add_theme_color_override(
		"font_color", Palette.TEXT if _tool.problem.is_empty() else Palette.negative()
	)
	reset_size()


func _process(_delta: float) -> void:
	if not visible:
		return
	var view: Vector2 = get_viewport_rect().size
	var at: Vector2 = view * 0.5
	if InputHints.device == InputGlyphs.Device.KEYBOARD:
		at = InputHints.pointer
	position = (at + OFFSET).min(view - size)
