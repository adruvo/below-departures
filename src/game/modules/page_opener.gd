class_name PageOpener
extends GameModule
## The pages a player opens by themselves, and what comes of them.

## So far away a landmark is looked at.
const LANDMARK_DISTANCE: float = 52.0


func begin() -> void:
	Rescue.tell_about_changes.call_deferred(game.airport, game.desk)


func open_works() -> void:
	if WorkCatalog.of(game.airport).is_empty():
		return
	var works: WorksPage = WorksPage.create(game.port)
	works.look_wanted.connect(_show_model)
	works.built.connect(on_work_built)
	game.desk.open(works)


func open_pause() -> void:
	if get_tree().paused:
		return
	game.keeper.store()
	get_tree().paused = true
	var page: PausePage = PausePage.create(Session.is_career() and game.airport.is_day())
	page.done.connect(func() -> void: get_tree().paused = false)
	page.menu_requested.connect(SceneRouter.go_to_menu)
	page.code_wanted.connect(_copy_code)
	page.day_again_wanted.connect(_begin_day_again)
	page.report_wanted.connect(HandIn.report.bind(game.airport.sim))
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
func _copy_code() -> void:
	DisplayServer.clipboard_set(ShareCode.of_airport(game.airport))
	Events.toast_requested.emit("CODE_COPIED")
