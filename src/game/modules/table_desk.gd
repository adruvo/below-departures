class_name TableDesk
extends NightDesk
## A board of the Model Room instead of a career: the slip with its three numbers, the next try,
## and the page when it is solved. There is no till and no tomorrow.

var _table: ModelTable
var _slip: BoardSlip


func join(new_game: Game) -> void:
	game = new_game
	_table = Session.table
	_slip = (game.ui() as TableShell).slip
	_slip.stop_wanted.connect(_table.again)
	_slip.clear_wanted.connect(_on_clear)
	_slip.answer_wanted.connect(_on_answer_wanted)
	_slip.room_wanted.connect(leave)
	_table.opened.connect(_on_opened)
	game.airport.machine_changed.connect(_show)
	game.airport.happened.connect(_on_event)
	game.tool.changed.connect(_show)


func begin() -> void:
	game.view.ground.show_grid(true)
	_show()


## The purse of a career opens the contracts, a board has none.
func open_contracts() -> void:
	pass


func back_to_building() -> void:
	pass


## Another try begins with the machine as it is.
func prepare_day() -> void:
	if _table.now().is_over:
		_table.again()


func fill_pause(page: PausePage) -> void:
	page.has_room_way = true
	page.can_stop = _table.now().is_running
	page.stop_wanted.connect(_table.again)
	page.clear_wanted.connect(_on_clear)
	page.room_wanted.connect(leave)


## Trouble on a board is what is wrong with it, as far as it may be asked.
func answer_trouble() -> bool:
	if _slip.can_answer():
		_on_answer_wanted()
	return _slip.can_answer()


## Back to the drawers.
func leave() -> void:
	game.keeper.store()
	game.is_closing = true
	SceneRouter.go_to_room()


func _show() -> void:
	_slip.show_board(RoomBook.new(Save.data).card(_table.board), _table.now())


func _on_event(event: Dictionary) -> void:
	if str(event["type"]) == "day_started":
		_show()
	elif str(event["type"]) == "day_ended":
		game.view.pace.level = 0
		game.tool.put_away()
		game.view.errands.add(_judge)


func _judge() -> void:
	var won: PackedInt32Array = _table.finish(Save.data)
	Save.save_game()
	_show()
	var now: BoardNow = _table.now()
	if not now.is_solved:
		Audio.play(&"ui_error")
		return
	var page: SolvedPage = SolvedPage.create(
		RoomBook.new(Save.data).card(_table.board), _table.now(), _curves(), won
	)
	page.again_wanted.connect(_table.again)
	page.next_wanted.connect(_open_next)
	page.room_wanted.connect(leave)
	page.code_wanted.connect(game.pages.copy_code)
	game.desk.open(page)


func _curves() -> Array[BoardCurve]:
	var numbers: PackedInt32Array = _table.airport.sim.scores()
	var curves: Array[BoardCurve] = []
	for number: int in numbers.size():
		curves.append(BoardCurve.of_bots(_table.board, number, numbers[number]))
	return curves


func _open_next() -> void:
	var next: String = RoomBook.new(Save.data).next_after(_table.board)
	if next.is_empty():
		leave()
		return
	game.is_closing = true
	Session.play_board(next)
	SceneRouter.go_to_game()


func _on_opened() -> void:
	game.view.pace.level = 0
	game.view.rebuild()
	game.ui().refresh()
	_show()


func _on_clear() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.warn(
		"BOARD_CLEAR_TITLE", "BOARD_CLEAR_TEXT", "BOARD_CLEAR"
	)
	game.desk.open(dialog)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				_table.clear()
	)


## The answer is honest, but at a repair the board keeps a question mark.
func _on_answer_wanted() -> void:
	var is_first: bool = (
		_table.now().is_silent and not RoomProfile.was_told(Save.data, _table.board)
	)
	if not is_first:
		_tell()
		return
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"BOARD_ASK_TITLE", "BOARD_ASK_TEXT", "BOARD_ASK_YES"
	)
	game.desk.open(dialog)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				_tell()
	)


func _tell() -> void:
	_slip.show_answers(_table.ask_what_is_wrong(Save.data))
	Save.save_game()
	_show()
