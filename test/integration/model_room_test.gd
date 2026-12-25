extends GdUnitTestSuite

## The Model Room from the drawers to a solved board, with the presses of a pad.

const ROOM: String = "res://src/game/room/model_room.tscn"
const GAME: String = "res://src/game/game.tscn"
const BOARD: String = "one_diverter"
const REPAIR: String = "kettle_line"

var _runner: GdUnitSceneRunner


func before_test() -> void:
	DevTools.force_automated = true
	var dir: String = create_temp_dir("model_room")
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	SaveProfile.store_airport(Save.data, Catalog.airports()[0], 5, true, [])
	ModelRoom.last_board = ""
	ModelRoom.last_drawer = 0
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)


func after_test() -> void:
	DevTools.force_automated = false
	get_tree().paused = false
	Session.play_career()
	Settings.reset_to_defaults()
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	Save.data = SaveMigrations.defaults()


func _open(scene: String) -> Node:
	_runner = scene_runner(scene)
	await _runner.simulate_frames(4)
	return _runner.scene()


func _pad(button: JoyButton) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_pressed
		_runner.scene().get_viewport().push_input(event)
		await _runner.simulate_frames(2)


func _keep_answer(board: String) -> void:
	var answer: Dictionary = RoomCatalog.answers(board)[0]
	RoomProfile.keep(Save.data, board, str(answer["code"]), RoomCatalog.numbers_of(answer), 1)


func _screen(room: Node) -> RoomScreen:
	return room.find_child("RoomScreen", true, false) as RoomScreen


func _focus() -> Control:
	return _runner.scene().get_viewport().gui_get_focus_owner()


func _open_game(board: String, solution: String = "") -> Game:
	Session.play_board(board, solution)
	return (await _open(GAME)) as Game


## The arrows used to jump over boards, because Godot guesses where the next one is.
func test_the_arrows_follow_the_table() -> void:
	var screen: RoomScreen = _screen(await _open(ROOM))
	assert_object(_focus()).is_same(screen.button_of(0))
	await _pad(JOY_BUTTON_DPAD_DOWN)
	assert_object(_focus()).is_same(screen.button_of(4))
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	assert_object(_focus()).is_same(screen.button_of(5))
	await _pad(JOY_BUTTON_DPAD_UP)
	assert_object(_focus()).is_same(screen.button_of(1))
	assert_int(RoomScreen.in_back_row(3)).is_equal(3)


## With several machines the slip asks which. The mouse on its way there chooses no other board.
func test_a_solved_board_asks_which_machine() -> void:
	_keep_answer(RoomCatalog.boards(0)[0])
	var screen: RoomScreen = _screen(await _open(ROOM))
	assert_bool(screen.is_taken()).is_false()
	await _pad(JOY_BUTTON_A)
	assert_bool(screen.is_taken()).is_true()
	screen.button_of(2).mouse_entered.emit()
	assert_bool(screen.is_taken()).is_true()
	await _pad(JOY_BUTTON_B)
	assert_object(_focus()).is_same(screen.button_of(0))
	screen.button_of(2).mouse_entered.emit()
	assert_object(_focus()).is_same(screen.button_of(2))


func test_a_shut_drawer_says_what_opens_it() -> void:
	var book: RoomBook = RoomBook.new(Save.data)
	assert_str(RoomScreen.why_shut(book.drawers()[0])).is_empty()
	assert_str(RoomScreen.why_shut(book.drawers()[1])).is_not_empty()
	assert_str(RoomScreen.why_shut(book.drawers()[1])).not_contains("ROOM_")


func test_a_board_is_solved_and_kept() -> void:
	var answer: Dictionary = RoomCatalog.answers(BOARD)[0]
	var game: Game = await _open_game(BOARD, str(answer["code"]))
	assert_bool(game.view.is_inside_tree() and Session.is_board()).is_true()
	assert_bool(game.ui().purse.visible).is_false()
	await _pad(JOY_BUTTON_DPAD_UP)
	assert_bool(game.airport.is_day()).is_true()
	game.airport.run(4000)
	await _runner.simulate_frames(20)
	assert_bool(RoomProfile.is_solved(Save.data, BOARD)).is_true()
	assert_object(game.find_child("SolvedPage", true, false)).is_not_null()


## A new best is a better number, not the same machine once more.
func test_the_same_machine_is_no_new_best() -> void:
	var answer: Dictionary = RoomCatalog.answers(BOARD)[0]
	var numbers: PackedInt32Array = RoomCatalog.numbers_of(answer)
	var code: String = str(answer["code"])
	assert_int(RoomProfile.keep(Save.data, BOARD, code, numbers, 1).size()).is_equal(3)
	assert_int(RoomProfile.keep(Save.data, BOARD, code, numbers, 1).size()).is_equal(0)
	numbers[0] -= 1
	assert_array(Array(RoomProfile.keep(Save.data, BOARD, "other", numbers, 1))).is_equal([0])


## At a repair the first question is one: the board keeps a mark for the answer.
func test_the_key_for_trouble_asks_what_is_wrong() -> void:
	var game: Game = await _open_game(REPAIR)
	await _pad(JOY_BUTTON_Y)
	assert_object(game.find_child("ConfirmDialog", true, false)).is_not_null()
	assert_bool(RoomProfile.was_told(Save.data, REPAIR)).is_false()


## A board stops from the page of the pause too: a pad does not reach the slip.
func test_a_pad_stops_a_board() -> void:
	var game: Game = await _open_game(BOARD)
	await _pad(JOY_BUTTON_DPAD_UP)
	assert_bool(game.airport.is_day()).is_true()
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	assert_bool(game.airport.is_day()).is_false()


## The door in the airport is there from the goal of the first one on.
func test_the_pause_leads_to_the_room() -> void:
	var page: PausePage = auto_free(PausePage.create())
	var game: Game = await _open_game(BOARD)
	game.night.fill_pause(page)
	assert_bool(page.has_room_way).is_true()
	var night: NightDesk = auto_free(NightDesk.new())
	Session.play_career()
	var other: PausePage = auto_free(PausePage.create())
	night.fill_pause(other)
	assert_bool(other.has_room_way).is_true()
	Save.data = SaveMigrations.defaults()
	var early: PausePage = auto_free(PausePage.create())
	night.fill_pause(early)
	assert_bool(early.has_room_way).is_false()
