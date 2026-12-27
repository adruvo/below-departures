class_name ShellLink
extends GameModule
## Joins the interface to the game. It writes the Hand and the Stage, and it alone knows what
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
## So near to the edge of the picture a carried flight moves it.
const EDGE: float = 26.0
## The line of a label ends so high over the floor.
const PART_HEIGHT: float = 0.6
## Room between a label and its machine.
const AROUND_LABEL: float = 50.0
## So far around a point parts are looked for.
const FIELDS_AROUND: int = 9

var ui: Shell:
	get:
		return _shell

var _shell: Shell
## The part whose label is open since the last frame.
var _uncovered: Vector2i = Floors.NOWHERE
var _port: Port
## Bigger than nothing while a flight hangs at the pointer near an edge: the picture moves there.
var _pull: Vector2 = Vector2.ZERO


## What is written in the books was written in another language.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _shell != null:
		_shell.refresh.call_deferred()


## Makes the interface, and the desk that lays the pages over it.
func join(new_game: Game) -> void:
	super(new_game)
	_port = game.port
	_port.stage.floors = game.airport.floors
	_shell = TableShell.new() if Session.is_board() else Shell.new()
	_shell.set_up(_port)
	game.layer.add_child(_shell)
	game.desk = PageDesk.new(_shell, game.layer)
	_join_panels()
	_join_hand()
	_join_stage()
	_port.page_wanted.connect(_on_page_wanted)
	_shell.wheel.tool_chosen.connect(_take_tool)


## Fills the panels that ask for more than the port.
static func set_up_panels(shell: Shell, tool: BuildTool) -> void:
	tool.selected.connect(
		func(part: Dictionary) -> void:
			var cell: Vector2i = Fields.cell(part) if not part.is_empty() else Floors.NOWHERE
			shell.part.show_part(cell, tool.is_by_key)
	)
	tool.take_field = shell.part.take_field
	shell.part.closed_by_player.connect(tool.selected.emit.bind({}))


## Once a frame.
func advance(delta: float) -> void:
	var pace: Pace = game.view.pace
	_port.stage.show_pace(pace.paused, pace.level, pace.is_running_ahead, pace.is_stuck)
	_follow()
	_shell.advance(delta)
	_uncover_part()
	if _pull != Vector2.ZERO:
		game.view.rig.pan(_pull, delta)


## A label that would lie on its own machine moves the picture, not itself.
func _uncover_part() -> void:
	var label: PartLabel = _shell.part
	var is_new: bool = label.visible and label.part.cell != _uncovered
	_uncovered = label.part.cell if label.visible else Floors.NOWHERE
	if not is_new:
		return
	var place: Rect2 = label.get_rect().grow(AROUND_LABEL)
	if not place.has_point(_port.stage.part_at):
		return
	var middle: float = label.position.x * 0.5
	if label.position.x < _shell.size.x * 0.5:
		middle = (place.end.x + _shell.size.x) * 0.5
	var rig: CameraRig = game.view.rig
	var eye: Vector2 = Vector2(middle / _shell.size.x, 0.5)
	rig.look_at_cell(Vector2(Floors.flat(label.part.cell)), rig.distance, rig.yaw, eye)


## Where the things stand that a label or a note is tied to.
func _follow() -> void:
	if _shell.part.visible:
		_port.stage.part_at = _on_screen(_shell.part.part.cell)
	if _port.stage.marked != Floors.NOWHERE:
		_port.stage.marked_at = _on_screen(_port.stage.marked)
	if _shell.hint.cell != Floors.NOWHERE:
		_port.stage.hint_at = _on_screen(_shell.hint.cell)


func _on_screen(cell: Vector2i) -> Vector2:
	return game.view.rig.camera.unproject_position(Floors.spot(cell, PART_HEIGHT))


## Where parts stand around a point of the screen.
func _parts_near(at: Vector2) -> PackedVector2Array:
	var there: Vector3 = game.view.rig.floor_point(at)
	var middle: Vector2i = Floors.on(game.view.floor, Vector2i(floori(there.x), floori(there.z)))
	var area: Rect2i = Rect2i(middle, Vector2i.ONE).grow(FIELDS_AROUND)
	var points: PackedVector2Array = []
	for part: Dictionary in game.airport.sim.parts_in(area):
		points.append(_on_screen(Fields.cell(part)))
	return points


func show_board() -> void:
	_shell.toggle_board()


func open_wheel() -> void:
	_shell.wheel.open()


## Whoever waits on the telephone comes first.
func show_trouble() -> void:
	if _shell.call.visible:
		_shell.call.pick_up()
	elif not game.night.answer_trouble():
		_shell.note.go_there()


func _join_panels() -> void:
	var tool: BuildTool = game.tool
	set_up_panels(_shell, tool)
	_shell.blueprints.taken.connect(tool.take_stamp)
	_shell.blueprints.code_wanted.connect(game.desk.open)
	tool.copied.connect(_shell.blueprints.offer)


func _join_hand() -> void:
	var hand: Hand = _port.hand
	var tool: BuildTool = game.tool
	hand.part_wanted.connect(tool.take_part)
	hand.tool_wanted.connect(_on_tool_wanted)
	hand.undo_wanted.connect(tool.undo)
	hand.redo_wanted.connect(tool.redo)
	tool.changed.connect(show_hand)
	# What lies under an empty hand may have been mended meanwhile.
	game.airport.machine_changed.connect(show_hand)
	tool.refused.connect(func(problem: String) -> void: hand.answered.emit(_reason(problem), true))
	tool.rules_filled.connect(_on_rules_filled)


func _join_stage() -> void:
	var stage: Stage = _port.stage
	var view: AirportView = game.view
	stage.parts_near = _parts_near
	stage.pause_wanted.connect(game.day.pause_time)
	stage.speed_wanted.connect(view.pace.choose)
	stage.ahead_wanted.connect(view.run_ahead)
	stage.open_wanted.connect(game.day.open_day)
	stage.floor_wanted.connect(game.change_floor)
	stage.place_wanted.connect(game.fly_to)
	stage.flight_pointed.connect(view.flight_marks.point_out)
	stage.flight_wanted.connect(_on_flight_wanted)
	stage.carried_to.connect(_on_carried)
	stage.put_down.connect(_on_put_down)
	stage.overlay_wanted.connect(_on_overlay_wanted)
	view.overlay.changed.connect(
		func(mode: FlowOverlay.Mode) -> void: stage.show_overlay(OVERLAYS[mode])
	)
	view.floor_changed.connect(stage.show_floor)


## Below the pointer lies a gate, or a wall between two: then the nearer one is meant.
func _on_carried(flight: int, at: Vector2) -> void:
	var view: AirportView = game.view
	var gate: int = -1 if _is_covered(at) else GateFinder.near(at, game.airport, view.rig)
	var is_possible: bool = gate >= 0 and _can_stand(flight, gate)
	_port.stage.gate_there = gate
	view.flight_marks.offer(gate, flight, is_possible)
	var room: Vector2 = view.get_viewport().get_visible_rect().size
	_pull = Vector2.ZERO
	if not _is_covered(at):
		_pull.x = float(at.x > room.x - EDGE) - float(at.x < EDGE)
		_pull.y = float(at.y > room.y - EDGE) - float(at.y < EDGE)


func _can_stand(flight: int, gate: int) -> bool:
	return (
		_port.read.board.flight_of(flight).gate == gate
		or _port.orders.can_move_flight(flight, gate).is_empty()
	)


func _on_put_down() -> void:
	_pull = Vector2.ZERO
	_port.stage.gate_there = -1
	game.view.flight_marks.offer(-1, -1, false)


func _is_covered(at: Vector2) -> bool:
	return _shell.covered().any(func(place: Rect2) -> bool: return place.has_point(at))


func _on_overlay_wanted(overlay: StringName) -> void:
	var mode: FlowOverlay.Mode = OVERLAYS.find_key(overlay)
	game.view.overlay.toggle(mode)


func _on_page_wanted(page: StringName) -> void:
	match page:
		&"pause":
			game.pages.open_pause()
		&"contracts":
			game.night.open_contracts()
		&"works":
			game.pages.open_works()
		&"shelf":
			game.pages.open_shelf()
		&"shift":
			game.shift.open()
		&"advice":
			game.guide.show_place()
		&"blueprints":
			_shell.blueprints.toggle()
		&"gate_plan":
			game.desk.open(GatePlan.create(_port))


## What the wheel offers besides parts, by the name of its icon.
func _take_tool(id: String) -> void:
	match id:
		"erase":
			game.tool.take_eraser()
		"copy":
			game.tool.take_copier()
		"blueprint":
			_shell.blueprints.toggle()
		"redo":
			game.tool.redo()
		"late":
			game.view.overlay.toggle(FlowOverlay.Mode.LATE)
		"floors":
			game.change_floor()
		"contract":
			game.night.open_contracts()
		"works":
			game.pages.open_works()
		"shelf":
			game.pages.open_shelf()
		"shift":
			game.shift.open()
		"show_me":
			game.guide.show_place()


func _on_tool_wanted(wanted: StringName) -> void:
	match wanted:
		Hand.ERASE:
			game.tool.take_eraser()
		Hand.COPY:
			game.tool.take_copier()
		_:
			game.tool.put_away()


## To the gate, or to the hall while nobody knows the gate.
func _on_flight_wanted(index: int) -> void:
	var flight: FlightNow = game.reader.board.flight_of(index)
	if flight.gate >= 0:
		game.fly_to(game.airport.chute_cell(flight.gate))
	else:
		game.fly_to(game.airport.source_cell(flight.hall))


## Writes for the interface what the hand holds and what lies below it.
func show_hand() -> void:
	var hand: Hand = _port.hand
	var tool: BuildTool = game.tool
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
	var tool: BuildTool = game.tool
	hand.sight = ""
	hand.is_above = is_instance_valid(tool.sign)
	hand.is_sight_bad = false
	if game.shift.is_pointing():
		hand.sight = game.shift.words()
	if tool.mode != BuildTool.Mode.SELECT or game.shift.is_pointing():
		return
	var airport: Airport = game.airport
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
		if PartCatalog.has_trait(str(part["kind"]), PartCatalog.RULE):
			var words: String = RuleText.sentence(game.airport, RuleText.rule_of(part))
			_port.hand.answered.emit(words, false)


func _reason(problem: String) -> String:
	return RefusalText.of(game.airport, problem, game.tool.plan, game.tool.blocked_at)
