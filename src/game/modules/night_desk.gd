class_name NightDesk
extends GameModule
## What follows the end of a day: the pages of the evening, and then the quiet building.

var _flow: NightFlow


func join(new_game: Game) -> void:
	super(new_game)
	_flow = NightFlow.new()
	add_child(_flow)
	_flow.set_up(game.airport, game.port, game.ui(), game.desk)
	_flow.finished.connect(back_to_building)
	_flow.goal_celebrated.connect(game.view.joy.show_goal)
	_flow.next_airport_pressed.connect(_on_next_airport)
	_flow.day_again_pressed.connect(_on_day_again)
	_flow.menu_pressed.connect(SceneRouter.go_to_menu)
	_flow.works_wanted.connect(_on_works_wanted)
	game.airport.happened.connect(_on_event)


func begin() -> void:
	if Edition.is_over(game.airport):
		_flow.open_demo_end.call_deferred()
	elif _flow.has_ending() and not game.airport.is_day():
		_flow.begin.call_deferred()
	else:
		_unpack.call_deferred()


## What was brought along, and then what the first evening of an airport is about. On the first
## airport of all somebody else leads.
func _unpack() -> void:
	Unpacking.offer(game.airport, game.desk, _on_unpacked)
	var is_first: bool = Fields.whole(game.airport.sim.books(), "day") == 1
	if game.desk.is_empty() and is_first and Session.is_career() and not game.guide.is_leading():
		_flow.open_contracts()


## A press on the key for trouble. True when it is answered here.
func answer_trouble() -> bool:
	return game.finale.look_at_bag()


## Whether the last pages of the career belong to this night.
func has_ending() -> bool:
	return _flow.has_ending() and not game.airport.is_day()


## The airport waits, and the way back from the Model Room leads here again.
func _on_room_wanted() -> void:
	ModelRoom.is_from_airport = true
	game.is_closing = true
	SceneRouter.go_to_room()


## Before the first bag of a day comes.
func prepare_day() -> void:
	pass


## The page of the pause belongs to an airport, or to something else.
func fill_pause(page: PausePage) -> void:
	page.has_room_way = Session.is_career() and RoomBook.new(Save.data).is_open()
	page.room_wanted.connect(_on_room_wanted)


## The contracts of the evening, or the ones that are signed when there is nothing to sign.
func open_contracts() -> void:
	if _flow.can_sign() or _flow.can_unlock():
		_flow.open_contracts()
	else:
		var page: SignedPage = SignedPage.create(game.port)
		page.news_heard.connect(_flow.open_contracts)
		game.desk.open(page)


func back_to_building() -> void:
	game.view.errands.add(game.view.refresh_land)
	game.guide.show_place()
	if not _flow.wanted_part.is_empty():
		game.tool.take_part(_flow.wanted_part)
	game.keeper.store()
	if game.port.read.till.has_saved_up():
		var words: Dictionary = {"work": game.port.read.till.saving}
		Events.toast_requested.emit(tr("TOAST_SAVED_UP").format(words))
	TillHelp.offer(game.airport, game.desk, game.keeper.store)


func _on_event(event: Dictionary) -> void:
	if str(event["type"]) == "day_ended":
		game.view.pace.level = 0
		game.tool.put_away()
		game.view.errands.add(game.finale.after.bind(_flow.begin))


func _on_works_wanted() -> void:
	var page: WorksPage = game.pages.open_works()
	page.done.connect(_on_works_done.bind(page))


func _on_works_done(page: WorksPage) -> void:
	if not page.has_called:
		back_to_building()


func _on_unpacked() -> void:
	game.view.refresh_land()
	game.pages.on_work_built()
	_flow.open_contracts()


func _on_day_again(with_machine: bool) -> void:
	game.keeper.store()
	game.is_closing = true
	Session.play_daily(Session.date, with_machine)
	SceneRouter.go_to_game()


func _on_next_airport() -> void:
	game.keeper.store()
	game.is_closing = true
	var next: int = Catalog.airports().find(game.airport.id) + 1
	SaveProfile.open_airport(Save.data, Catalog.airports()[next])
	Save.save_game()
	SceneRouter.go_to_game()
