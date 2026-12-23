class_name BuildView
extends Node3D
## Draws what the build tool is about to do: ghosts of new parts, frames around fields.

const POINTER: Color = Color(1.0, 0.78, 0.17, 0.9)
const CLEAR: Color = Color(1.0, 0.32, 0.27, 0.95)
const COPY: Color = Color(0.33, 0.84, 1.0, 0.95)

var _tool: BuildTool
var _view: AirportView
var _pointer: Marker = Marker.new()
var _selection: Marker = Marker.new()


func set_up(tool: BuildTool, view: AirportView) -> void:
	_tool = tool
	_view = view
	add_child(_pointer)
	add_child(_selection)
	tool.changed.connect(_refresh)
	tool.selected.connect(_on_selected)


func _refresh() -> void:
	var is_building: bool = _tool.mode != BuildTool.Mode.SELECT
	_view.ground.show_grid(is_building)
	_view.decor.step_aside(is_building)
	_view.ducts.step_aside(is_building)
	if _tool.plan.is_empty():
		_view.ghost.clear()
	else:
		_view.ghost.show_parts(_view.airport.sim, _tool.plan, _tool.problem.is_empty())
	if _tool.cell == BuildTool.NOWHERE:
		_pointer.visible = false
	elif _tool.area.has_area():
		var erases: bool = _tool.mode == BuildTool.Mode.ERASE
		_pointer.show_over(_tool.area, CLEAR if erases else COPY)
	else:
		_pointer.show_over(Rect2i(_tool.cell, Vector2i.ONE), POINTER)


func _on_selected(part: Dictionary) -> void:
	_selection.visible = not part.is_empty()
	if not part.is_empty():
		_selection.show_over(Rect2i(Fields.cell(part), Vector2i.ONE), Color.WHITE)
