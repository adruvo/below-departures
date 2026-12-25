class_name DayDesk
extends GameModule
## Opens the airport and runs the clock.

var _opening: OpeningCheck = OpeningCheck.new()


func join(new_game: Game) -> void:
	super(new_game)
	game.view.came_to_a_stop.connect(func() -> void: game.view.pace.level = 0)


func begin() -> void:
	if game.guide.is_leading():
		open_day()
	elif game.airport.is_day():
		# Whoever comes back in the middle of a day looks around first.
		game.view.pace.paused = true


## Opens the airport, after a question when bags of tomorrow cannot get to their gates.
func open_day() -> void:
	if game.airport.is_day():
		return
	game.night.prepare_day()
	var worries: Array[Dictionary] = _opening.worries(game.airport)
	# To try is what a board is for.
	if worries.is_empty() or game.guide.is_leading() or Session.is_board():
		begin_day()
		return
	var dialog: ConfirmDialog = OpeningCheck.dialog(game.airport, worries)
	game.desk.open(dialog)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				_opening.wave_through(worries)
				begin_day()
			else:
				_show_worry(worries[0])
	)


func begin_day() -> void:
	if not game.airport.order({"do": "open_day"}).is_empty():
		return
	game.view.pace.paused = false
	game.guide.put_place_away()
	game.keeper.store(true)


func pause_time() -> void:
	if game.airport.is_day():
		game.view.pace.paused = not game.view.pace.paused
	else:
		open_day()


## Beyond the highest speed time runs ahead to the next thing that needs the player.
func faster() -> void:
	if game.view.pace.level < Pace.SPEEDS.size() - 1:
		game.view.pace.change(1)
	elif game.airport.is_day():
		game.view.run_ahead()


func _show_worry(fault: Dictionary) -> void:
	var cell: Vector2i = Fields.cell(fault)
	game.fly_to(cell)
	game.tool.put_away()
	game.tool.look_at_part(cell)
