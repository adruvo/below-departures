class_name CursorLabel
extends PanelContainer
## Follows the pointer while something is planned: price, or why it cannot be built. With empty
## hands it says what is wrong with the part below. Over a panel it says nothing.

const OFFSET: Vector2 = Vector2(28.0, 24.0)

var _airport: Airport
var _tool: BuildTool
var _hud: Hud
var _label: Label


func set_up(airport: Airport, tool: BuildTool, hud: Hud) -> void:
	_airport = airport
	_tool = tool
	_hud = hud
	theme_type_variation = &"BoardPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Ui.label(self, "", &"PlateLabel", false)
	visible = false
	tool.changed.connect(_refresh)


func _refresh() -> void:
	if _tool.mode == BuildTool.Mode.SELECT:
		_show_fault()
		return
	visible = not _tool.plan.is_empty() and (_tool.cost != 0 or not _tool.problem.is_empty())
	if _tool.problem.is_empty():
		_label.text = Ui.money(-_tool.cost) if _tool.cost > 0 else "+" + Ui.money(-_tool.cost)
	else:
		_label.text = tr("ERROR_" + _tool.problem.to_upper())
	_label.add_theme_color_override(
		"font_color", Palette.TEXT if _tool.problem.is_empty() else Palette.negative()
	)
	reset_size()


func _show_fault() -> void:
	var fault: Dictionary = _airport.fault_at(_tool.cell)
	visible = not fault.is_empty()
	if visible:
		_label.text = CauseText.title(_airport, fault)
		_label.add_theme_color_override("font_color", Palette.ACCENT)
	reset_size()


func _process(_delta: float) -> void:
	if not visible:
		return
	var view: Vector2 = get_viewport_rect().size
	var at: Vector2 = view * 0.5
	if InputHints.device == InputGlyphs.Device.KEYBOARD:
		at = InputHints.pointer
	var is_over_panel: bool = _hud.covered().any(
		func(panel: Rect2) -> bool: return panel.has_point(at)
	)
	modulate.a = 0.0 if is_over_panel else 1.0
	position = (at + OFFSET).min(view - size)
