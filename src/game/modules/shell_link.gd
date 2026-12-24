class_name ShellLink
extends UiLink
## Joins the new interface to the game. It writes the Hand and the Stage, and it alone knows what
## the wishes of both of them mean.

const MODES: Dictionary[BuildTool.Mode, StringName] = {
	BuildTool.Mode.SELECT: Hand.NOTHING,
	BuildTool.Mode.PART: Hand.PART,
	BuildTool.Mode.ERASE: Hand.ERASE,
	BuildTool.Mode.COPY: Hand.COPY,
	BuildTool.Mode.PASTE: Hand.STAMP,
}
const OVERLAYS: Dictionary[FlowOverlay.Mode, StringName] = {
	FlowOverlay.Mode.NONE: &"",
	FlowOverlay.Mode.HEAT: Stage.HEAT,
	FlowOverlay.Mode.LATE: Stage.LATE,
}

var _shell: Shell
var _port: Port


func advance(delta: float) -> void:
	var pace: Pace = _game.view.pace
	_port.stage.show_pace(pace.paused, pace.level, pace.is_running_ahead, pace.is_stuck)
	_shell.advance(delta)


func show_board() -> void:
	_shell.toggle_board()


func open_wheel() -> void:
	_shell.wheel.open()


func show_trouble() -> void:
	_shell.note.go_there()


func _make() -> AirportUi:
	_port = _game.port
	_port.stage.floors = _game.airport.floors
	_shell = Shell.new()
	_shell.set_up(_port)
	return _shell


func _join_rest() -> void:
	_join_hand()
	_join_stage()
	_port.page_wanted.connect(_on_page_wanted)
	_shell.wheel.tool_chosen.connect(_take_tool)


func _join_hand() -> void:
	var hand: Hand = _port.hand
	var tool: BuildTool = _game.tool
	hand.part_wanted.connect(tool.take_part)
	hand.tool_wanted.connect(_on_tool_wanted)
	hand.undo_wanted.connect(tool.undo)
	hand.redo_wanted.connect(tool.redo)
	tool.changed.connect(_show_hand)
	tool.refused.connect(func(problem: String) -> void: hand.answered.emit(_reason(problem), true))
	tool.rules_filled.connect(_on_rules_filled)


func _join_stage() -> void:
	var stage: Stage = _port.stage
	var view: AirportView = _game.view
	stage.pause_wanted.connect(_game.pause_time)
	stage.speed_wanted.connect(view.pace.choose)
	stage.ahead_wanted.connect(view.run_ahead)
	stage.open_wanted.connect(_game.open_day)
	stage.floor_wanted.connect(_game.change_floor)
	stage.place_wanted.connect(_game.fly_to)
	stage.flight_pointed.connect(view.flight_marks.point_out)
	stage.flight_wanted.connect(_on_flight_wanted)
	stage.overlay_wanted.connect(_on_overlay_wanted)
	view.overlay.changed.connect(
		func(mode: FlowOverlay.Mode) -> void: stage.show_overlay(OVERLAYS[mode])
	)
	view.floor_changed.connect(stage.show_floor)


func _on_overlay_wanted(overlay: StringName) -> void:
	var mode: FlowOverlay.Mode = OVERLAYS.find_key(overlay)
	_game.view.overlay.toggle(mode)


func _on_page_wanted(page: StringName) -> void:
	match page:
		&"pause":
			_game.open_pause()
		&"contracts":
			_game.open_contracts()
		&"works":
			_game.open_works()
		&"blueprints":
			_shell.blueprints.toggle()


func _on_tool_wanted(wanted: StringName) -> void:
	match wanted:
		Hand.ERASE:
			_game.tool.take_eraser()
		Hand.COPY:
			_game.tool.take_copier()
		_:
			_game.tool.put_away()


## To the gate, or to the hall while nobody knows the gate.
func _on_flight_wanted(index: int) -> void:
	var flight: FlightNow = _game.reader.board.flight_of(index)
	if flight.gate >= 0:
		_game.fly_to(_game.airport.chute_cell(flight.gate))
	else:
		_game.fly_to(_game.airport.source_cell(flight.hall))


func _show_hand() -> void:
	var hand: Hand = _port.hand
	var tool: BuildTool = _game.tool
	hand.hold(MODES[tool.mode], tool.kind)
	hand.cost = tool.cost
	hand.count = tool.plan.size()
	hand.problem = _reason(tool.problem) if not tool.problem.is_empty() else ""
	hand.remark = ""
	if tool.is_dragging and not tool.stop.is_empty():
		hand.remark = _reason(tool.stop)
	elif not tool.turns.is_empty():
		hand.remark = tr("BUILD_TURNS").format({"count": tool.turns.size()})
	_look_below()
	hand.moved.emit()


## What the empty hand points at.
func _look_below() -> void:
	var hand: Hand = _port.hand
	var tool: BuildTool = _game.tool
	hand.sight = ""
	hand.is_above = is_instance_valid(tool.sign)
	if tool.mode != BuildTool.Mode.SELECT:
		return
	var airport: Airport = _game.airport
	var fault: Dictionary = airport.fault_at(tool.meant_cell())
	hand.is_sight_bad = not fault.is_empty()
	if hand.is_sight_bad:
		hand.sight = CauseText.title(airport, fault)
		return
	var rule: Dictionary = RuleText.rule_of(airport.sim.part_at(tool.meant_cell()))
	if not rule.is_empty():
		hand.sight = RuleText.in_lines(airport, rule)


func _on_rules_filled(parts: Array) -> void:
	for part: Dictionary in parts:
		if PartCatalog.WITH_RULE.has(str(part["kind"])):
			var words: String = RuleText.sentence(_game.airport, RuleText.rule_of(part))
			_port.hand.answered.emit(words, false)


func _reason(problem: String) -> String:
	if problem == BuildTool.IN_THE_WAY:
		var part: Dictionary = _game.airport.sim.part_at(_game.tool.blocked_at)
		if not part.is_empty():
			return tr("BUILD_IN_THE_WAY").format({"part": tr(PartCatalog.title(str(part["kind"])))})
	return tr("ERROR_" + problem.to_upper())
