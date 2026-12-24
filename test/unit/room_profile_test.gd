extends GdUnitTestSuite

## What the player has solved in the Model Room, and which drawers are open because of it.

const EDITION: int = 7
const BOARD: String = "short_belts"


func after_test() -> void:
	Edition.is_demo_forced = false


func _profile(finished: PackedStringArray, begun: PackedStringArray = []) -> Dictionary:
	var data: Dictionary = SaveMigrations.defaults()
	for airport: String in finished:
		SaveProfile.store_airport(data, airport, 5, true, [])
	for airport: String in begun:
		SaveProfile.store_airport(data, airport, 1, false, [])
	return data


func _solve(data: Dictionary, drawer: int, count: int) -> void:
	for board: String in RoomCatalog.boards(drawer).slice(0, count):
		RoomProfile.keep(data, board, "code", [10, 10, 10], EDITION)


func test_the_best_of_each_number_is_kept_and_nothing_else() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_int(RoomProfile.best(data, BOARD, 0)).is_equal(-1)
	var won: Array = []
	won.append(Array(RoomProfile.keep(data, BOARD, "first", [100, 20, 300], EDITION)))
	won.append(Array(RoomProfile.keep(data, BOARD, "cheap", [50, 30, 400], EDITION)))
	won.append(Array(RoomProfile.keep(data, BOARD, "quick", [500, 30, 200], EDITION)))
	won.append(Array(RoomProfile.keep(data, BOARD, "worse", [501, 31, 201], EDITION)))
	assert_array(won).is_equal([[0, 1, 2], [0], [2], []])
	var codes: Array = RoomProfile.solutions(data, BOARD).map(
		func(solution: Dictionary) -> String: return solution["code"]
	)
	assert_array(codes).contains_exactly_in_any_order(["cheap", "first", "quick"])
	RoomProfile.keep(data, BOARD, "all", [40, 10, 100], EDITION)
	assert_int(RoomProfile.solutions(data, BOARD).size()).is_equal(1)
	assert_int(RoomProfile.best(data, BOARD, 2)).is_equal(100)


## Between two that are equal in a number the others decide.
func test_a_solution_that_is_as_good_and_smaller_takes_the_place() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	RoomProfile.keep(data, BOARD, "wide", [100, 20, 300], EDITION)
	RoomProfile.keep(data, BOARD, "narrow", [100, 19, 300], EDITION)
	assert_str(str(RoomProfile.best_solution(data, BOARD, 0)["code"])).is_equal("narrow")
	assert_int(RoomProfile.solutions(data, BOARD).size()).is_equal(1)


## After an update the old numbers may be out of reach, or far too good.
func test_solutions_of_an_older_edition_give_way() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	RoomProfile.keep(data, BOARD, "old", [1, 1, 1], EDITION)
	assert_int(RoomProfile.best(data, BOARD, 0)).is_equal(1)
	RoomProfile.keep(data, BOARD, "new", [100, 20, 300], EDITION + 1)
	assert_int(RoomProfile.best(data, BOARD, 0)).is_equal(100)
	assert_int(RoomProfile.solutions(data, BOARD).size()).is_equal(1)


func test_a_file_changed_by_hand_harms_nobody() -> void:
	var broken: Array = [
		3,
		{},
		{"code": "a"},
		{"code": "a", "numbers": [1, "x", 3], "edition": 7},
		{"code": "a", "numbers": [1, 2], "edition": 7}
	]
	for entry: Variant in [4, {"solutions": 3}, {"solutions": broken, "edition": "x"}]:
		var data: Dictionary = {"room": {BOARD: entry}}
		assert_bool(RoomProfile.is_solved(data, BOARD)).is_false()
		RoomProfile.keep(data, BOARD, "good", [1, 2, 3], EDITION)
		assert_int(RoomProfile.best(data, BOARD, 1)).is_equal(2)
	assert_bool(RoomProfile.is_solved({"room": []}, BOARD)).is_false()


func test_what_is_kept_survives_the_file() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	RoomProfile.keep(data, BOARD, "first", [100, 20, 300], 4294967295)
	RoomProfile.mark_told(data, BOARD)
	var read: Dictionary = JSON.parse_string(SaveStore.text_of(data))
	var again: Dictionary = SaveMigrations.migrate(read)
	assert_int(RoomProfile.best(again, BOARD, 2)).is_equal(300)
	assert_bool(RoomProfile.was_told(again, BOARD)).is_true()
	var solution: Dictionary = RoomProfile.best_solution(again, BOARD, 0)
	assert_int(RoomProfile.edition_of(solution)).is_equal(4294967295)


func test_the_room_opens_with_the_goal_of_the_first_airport() -> void:
	assert_bool(RoomProfile.is_room_open(_profile([], ["puddleton"]))).is_false()
	var data: Dictionary = _profile(["puddleton"])
	assert_bool(RoomProfile.is_room_open(data)).is_true()
	assert_bool(RoomProfile.is_drawer_open(data, 0)).is_true()
	SaveProfile.switch_career(data, 1)
	assert_bool(RoomProfile.is_room_open(data)).is_true()
	Edition.is_demo_forced = true
	assert_bool(RoomProfile.is_room_open(data)).is_false()


func test_a_drawer_needs_boards_of_the_one_before_and_an_airport() -> void:
	var data: Dictionary = _profile(["puddleton"])
	assert_bool(RoomProfile.is_drawer_open(data, 1)).is_false()
	_solve(data, 0, 3)
	assert_int(RoomProfile.missing(data, 1)).is_equal(1)
	_solve(data, 0, 4)
	assert_int(RoomProfile.missing(data, 1)).is_equal(0)
	assert_bool(RoomProfile.is_drawer_open(data, 1)).is_false()
	SaveProfile.store_airport(data, "alpine_halt", 1, false, [])
	assert_bool(RoomProfile.is_drawer_open(data, 1)).is_true()


func test_the_book_tells_what_a_screen_shows() -> void:
	var data: Dictionary = _profile(["puddleton"])
	RoomProfile.keep(data, BOARD, "first", [100, 20, 300], EDITION)
	var book: RoomBook = RoomBook.new(data)
	var drawers: Array[RoomDrawer] = book.drawers()
	assert_bool(book.is_open()).is_true()
	assert_int(drawers.size()).is_equal(RoomCatalog.drawers().size())
	assert_int(drawers[0].solved).is_equal(1)
	assert_int(drawers[1].missing).is_equal(3)
	assert_str(drawers[1].airport).is_equal(tr("AIRPORT_ALPINE_HALT"))
	var number: int = 0
	for drawer: RoomDrawer in drawers:
		for card: BoardCard in drawer.boards:
			number += 1
			assert_int(card.number).is_equal(number)
			assert_str(card.title).is_not_equal(ModelBoard.title(card.id))
			assert_str(card.request).is_not_equal(ModelBoard.request(card.id))
	var first: BoardCard = drawers[0].boards[0]
	assert_bool(first.is_solved).is_true()
	assert_array(Array(first.best)).is_equal([100, 20, 300])
	assert_int(RoomCatalog.number_of("no_such_board")).is_equal(0)
