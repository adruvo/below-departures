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
## Over the field that is in the way.
var _blocked: Marker = Marker.new()
## Over old belts that would lead somewhere else.
var _turned: Array[Marker] = []
var _speeds: SpeedFrames = SpeedFrames.new()
var _line: SignLine = SignLine.new()


func set_up(tool: BuildTool, view: AirportView) -> void:
	_tool = tool
	_view = view
	add_child(_pointer)
	add_child(_selection)
	add_child(_blocked)
	add_child(_speeds)
	add_child(_line)
	tool.changed.connect(_refresh)
	view.airport.machine_changed.connect(_show_speeds)
	view.floor_changed.connect(func(_floor: int) -> void: _show_speeds())
	tool.selected.connect(_on_selected)


func _refresh() -> void:
	var is_building: bool = _tool.mode != BuildTool.Mode.SELECT
	_view.ground.show_grid(is_building)
	_view.step_aside(is_building)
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
	_blocked.visible = _tool.blocked_at != BuildTool.NOWHERE
	if _blocked.visible:
		_blocked.show_over(Rect2i(_tool.blocked_at, Vector2i.ONE), CLEAR)
	_mark_red()
	# Its machine may have been taken away a moment ago.
	_line.lead(_tool.sign if is_instance_valid(_tool.sign) else null)
	if _speeds.visible != _lays_belts():
		_show_speeds()


func _lays_belts() -> bool:
	return PartCatalog.lay_of(_tool.kind) == PartCatalog.Lay.DRAG


func _show_speeds() -> void:
	_speeds.visible = _lays_belts()
	if _speeds.visible:
		_speeds.show_belts(_view.airport.sim, _view.floor)


## The belts that would turn, or the fields where nothing can be built.
func _mark_red() -> void:
	var fields: Array[Vector2i] = _tool.turns
	if _tool.problem == "no_ground":
		fields = RefusalText.bad_fields(_view.airport, _tool.plan)
	while _turned.size() < fields.size():
		var marker: Marker = Marker.new()
		add_child(marker)
		_turned.append(marker)
	for index: int in _turned.size():
		_turned[index].visible = index < fields.size()
		if _turned[index].visible:
			_turned[index].show_over(Rect2i(fields[index], Vector2i.ONE), CLEAR)


func _on_selected(part: Dictionary) -> void:
	_selection.visible = not part.is_empty()
	if not part.is_empty():
		_selection.show_over(Rect2i(Fields.cell(part), Vector2i.ONE), Color.WHITE)
