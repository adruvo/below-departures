class_name UiLink
extends Node
## Joins an interface to the game: what it shows of the hand and the picture, and what becomes of
## its wishes. This much is the same for the old interface and the new one.

var ui: AirportUi

var _game: Game


## Makes the interface and puts it on a layer.
func join(game: Game, layer: Node) -> AirportUi:
	_game = game
	ui = _make()
	layer.add_child(ui)
	_join_panels()
	_join_rest()
	game.airport.books_changed.connect(ui.refresh)
	return ui


## Once a frame.
func advance(_delta: float) -> void:
	pass


func show_board() -> void:
	pass


func open_wheel() -> void:
	pass


func show_trouble() -> void:
	pass


func _make() -> AirportUi:
	return null


func _join_rest() -> void:
	pass


## Fills the panels that both interfaces share.
static func set_up_panels(
	panels: AirportUi, airport: Airport, tool: BuildTool, overlay: FlowOverlay
) -> void:
	panels.board.set_up(airport)
	panels.board.folded.connect(panels.gates.close)
	panels.board.gate_wanted.connect(panels.gates.toggle)
	tool.changed.connect(
		func() -> void: panels.board.set_building(tool.mode != BuildTool.Mode.SELECT)
	)
	panels.gates.set_up(airport)
	panels.legend.set_up(airport, overlay)
	panels.part.set_up(airport, tool)
	panels.blueprints.set_up(airport)


func _join_panels() -> void:
	var tool: BuildTool = _game.tool
	set_up_panels(ui, _game.airport, tool, _game.view.overlay)
	ui.board.flapped.connect(func() -> void: Audio.play(&"flap"))
	ui.board.trouble_list().place_wanted.connect(_game.fly_to)
	ui.board.flight_pointed.connect(_game.view.flight_marks.point_out)
	ui.gates.chosen.connect(_on_gate_chosen)
	ui.blueprints.taken.connect(tool.take_stamp)
	ui.blueprints.code_wanted.connect(_game.open_page)
	tool.copied.connect(ui.blueprints.offer)


func _on_gate_chosen(flight: int, gate: int) -> void:
	if _game.orders.move_flight(flight, gate).is_empty():
		ui.board.refresh()
		Audio.play(&"place")
	else:
		Audio.play(&"ui_error")


## What the wheel offers besides parts, by the name of its icon.
func _take_tool(id: String) -> void:
	match id:
		"erase":
			_game.tool.take_eraser()
		"copy":
			_game.tool.take_copier()
		"blueprint":
			ui.blueprints.toggle()
		"redo":
			_game.tool.redo()
		"late":
			_game.view.overlay.toggle(FlowOverlay.Mode.LATE)
		"floors":
			_game.change_floor()
		"contract":
			_game.open_contracts()
		"works":
			_game.open_works()
