class_name CursorLabel
extends PanelContainer
## Follows the pointer while something is planned: price, or why it cannot be built. With empty
## hands it says what is wrong with the part below, or which bags leave there. Over a panel it says
## nothing.

## How long an answer stays.
const SAY_SECONDS: float = 2.0
const OFFSET: Vector2 = Vector2(28.0, 24.0)

var _airport: Airport
var _tool: BuildTool
var _hud: Hud
var _label: Label
## Until when the last answer stays, in seconds of this label.
var _say_left: float = 0.0


func set_up(airport: Airport, tool: BuildTool, hud: Hud) -> void:
	_airport = airport
	_tool = tool
	_hud = hud
	theme_type_variation = &"BoardPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Ui.label(self, "", &"PlateLabel", false)
	visible = false
	tool.changed.connect(_refresh)
	tool.refused.connect(func(problem: String) -> void: _say(_reason(problem), Palette.negative()))
	tool.rules_filled.connect(_on_rules_filled)


## An answer to a click. It stays until the pointer has something else to say.
func _say(text: String, color: Color) -> void:
	_show(text, color)
	_say_left = SAY_SECONDS


func _on_rules_filled(parts: Array) -> void:
	for part: Dictionary in parts:
		if PartCatalog.has_trait(str(part["kind"]), PartCatalog.RULE):
			_say(RuleText.sentence(_airport, RuleText.rule_of(part)), Palette.ACCENT)


func _show(text: String, color: Color) -> void:
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	visible = true
	reset_size()


func _refresh() -> void:
	if _tool.mode == BuildTool.Mode.SELECT:
		_show_fault()
		return
	if not _tool.problem.is_empty():
		_say_left = 0.0
		_show(_reason(_tool.problem), Palette.negative())
		return
	var lines: PackedStringArray = PackedStringArray()
	if _tool.cost != 0:
		var sign_of_it: String = "" if _tool.cost > 0 else "+"
		lines.append(sign_of_it + Ui.money(-_tool.cost))
	if _tool.is_dragging and not _tool.stop.is_empty():
		lines.append(_reason(_tool.stop))
	if not _tool.turns.is_empty():
		lines.append(tr("BUILD_TURNS").format({"count": _tool.turns.size()}))
	if lines.is_empty():
		visible = _say_left > 0.0
	elif _say_left <= 0.0:
		_show("\n".join(lines), Palette.TEXT if lines.size() == 1 else Palette.ACCENT)


func _reason(problem: String) -> String:
	return tr("ERROR_" + problem.to_upper())


func _show_fault() -> void:
	var fault: Dictionary = _airport.fault_at(_tool.meant_cell())
	var rule: Dictionary = RuleText.rule_of(_airport.sim.part_at(_tool.meant_cell()))
	visible = _say_left > 0.0
	if not fault.is_empty():
		_show(CauseText.title(_airport, fault), Palette.ACCENT)
	elif not rule.is_empty():
		_show(RuleText.in_lines(_airport, rule), Palette.TEXT)


func _process(delta: float) -> void:
	if not visible:
		return
	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			_refresh()
	var view: Vector2 = get_viewport_rect().size
	var at: Vector2 = view * 0.5
	if InputHints.device == InputGlyphs.Device.KEYBOARD:
		at = InputHints.pointer
	var is_over_panel: bool = _hud.covered().any(
		func(panel: Rect2) -> bool: return panel.has_point(at)
	)
	modulate.a = 0.0 if is_over_panel else 1.0
	var away: Vector2 = OFFSET
	if is_instance_valid(_tool.sign):
		# The machine a sign means lies below it.
		away.y = -OFFSET.y - size.y
	position = (at + away).clamp(Vector2.ZERO, view - size)
