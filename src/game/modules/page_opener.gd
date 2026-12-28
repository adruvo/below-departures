class_name PageOpener
extends GameModule
## The pages a player opens by themselves, and what comes of them.

## So far away a landmark is looked at.
const LANDMARK_DISTANCE: float = 52.0


func begin() -> void:
	Rescue.tell_about_changes.call_deferred(game.airport, game.desk)


## Null while nobody builds here.
func open_works() -> WorksPage:
	if not game.port.read.till.has_works:
		return null
	var works: WorksPage = WorksPage.create(game.port)
	works.look_wanted.connect(_show_model)
	works.built.connect(on_work_built)
	works.done.connect(_answer_call.bind(works))
	game.desk.open(works)
	return works


## An airline that called because of a work: its contract is the next thing on the desk.
func _answer_call(works: WorksPage) -> void:
	if works.has_called:
		game.night.open_contracts()


## What stands in front of the desks of a hall. Null where nothing can.
func open_hall(hall: int) -> HallPage:
	if not game.port.read.halls.is_open(hall):
		return null
	var page: HallPage = HallPage.create(game.port, hall)
	page.done.connect(
		func() -> void:
			game.view.halls.refresh()
			game.keeper.store()
	)
	game.desk.open(page)
	return page


## What lies in the lost and found.
func open_shelf() -> void:
	if not game.port.read.shelf.is_there():
		return
	var page: ShelfPage = ShelfPage.create(game.port)
	page.done.connect(game.keeper.store)
	game.desk.open(page)


func open_pause() -> void:
	if get_tree().paused:
		return
	game.keeper.store()
	get_tree().paused = true
	var can_begin_again: bool = Session.is_career() and game.airport.is_day()
	var page: PausePage = PausePage.create(Session.is_board(), can_begin_again)
	page.done.connect(func() -> void: get_tree().paused = false)
	page.menu_requested.connect(SceneRouter.go_to_menu)
	page.code_wanted.connect(copy_code)
	page.day_again_wanted.connect(_begin_day_again)
	page.report_wanted.connect(HandIn.report.bind(game.airport.sim))
	game.night.fill_pause(page)
	game.desk.open(page)


## What was built today is gone with the day: the airport is read as it was this morning.
func _begin_day_again() -> void:
	if Career.begin_day_again(game.airport):
		game.is_closing = true
		SceneRouter.go_to_game()
	else:
		Events.toast_requested.emit("TOAST_NO_MORNING")


func on_work_built() -> void:
	game.view.show_livery()
	game.ui().refresh()
	game.keeper.store()


## Before a landmark is paid it stands there, see-through.
func _show_model(work: String) -> void:
	var place: Vector2 = game.view.works.show_model(work)
	if place != Vector2.INF:
		game.view.show_floor(0)
		game.view.rig.look_at_cell(place, LANDMARK_DISTANCE, AirportView.START_YAW)


## The whole airport as a code, ready to be pasted into a chat.
func copy_code() -> void:
	var is_board: bool = Session.is_board()
	var code: String = Session.table.code() if is_board else ShareCode.of_airport(game.airport)
	DisplayServer.clipboard_set(code)
	Events.toast_requested.emit("CODE_COPIED")
