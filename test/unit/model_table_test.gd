extends GdUnitTestSuite

## A board of the Model Room as its screen will play it, and the jury of its leaderboards.

const BOARD: String = "short_belts"
const REPAIR: String = "kettle_line"

var _before: PlatformBackend
var _backend: NullBackend


func before_test() -> void:
	_before = Platform.backend
	_backend = NullBackend.new()
	Platform.backend = _backend


func after_test() -> void:
	Platform.backend = _before


func _answer(board: String) -> Dictionary:
	return RoomCatalog.answers(board)[0]


func _belt(table: ModelTable, cell: Vector2i, dir: String) -> void:
	var belt: Dictionary = {"kind": "belt", "cell": [cell.x, cell.y], "dir": dir}
	assert_str(table.airport.order({"do": "edit", "place": [belt]})).is_empty()


func _play(table: ModelTable) -> void:
	assert_str(table.run()).is_empty()
	while table.airport.is_day():
		table.airport.run(200)


func test_a_solution_is_kept_and_handed_in_once() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	var answer: Dictionary = _answer(BOARD)
	var numbers: PackedInt32Array = RoomCatalog.numbers_of(answer)
	var table: ModelTable = ModelTable.new(BOARD, str(answer["code"]))
	var before: BoardNow = table.now()
	assert_array([before.price, before.room, before.time]).is_equal([numbers[0], numbers[1], -1])
	assert_int(table.finish(data).size()).is_equal(0)
	_play(table)
	var after: BoardNow = table.now()
	assert_bool(after.is_over and after.is_solved).is_true()
	assert_int(after.time).is_equal(numbers[2])
	assert_int(after.delivered).is_equal(after.planned)
	assert_array(Array(table.finish(data))).is_equal([0, 1, 2])
	assert_int(table.finish(data).size()).is_equal(0)
	assert_str(str(RoomProfile.best_solution(data, BOARD, 0)["code"])).is_equal(table.code())


## The next try has the same machine, whether the last one is over or not.
func test_a_board_is_opened_again_with_its_machine() -> void:
	var table: ModelTable = ModelTable.new(BOARD, str(_answer(BOARD)["code"]))
	var code: String = table.code()
	var opened: Array = []
	table.opened.connect(func() -> void: opened.append(true))
	table.run()
	table.airport.run(20)
	assert_bool(table.now().is_running).is_true()
	table.again()
	assert_bool(table.now().is_running).is_false()
	assert_str(table.code()).is_equal(code)
	table.clear()
	assert_int(table.now().room).is_equal(0)
	assert_str(table.lay(code)).is_empty()
	assert_str(table.code()).is_equal(code)
	assert_int(opened.size()).is_equal(3)
	assert_str(table.lay("no code")).is_equal("not_offered")
	assert_str(table.lay(str(_answer("snake")["code"]))).is_equal("not_offered")
	assert_str(table.code()).is_equal(code)


func test_a_board_that_is_not_solved_has_no_numbers() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	var table: ModelTable = ModelTable.new(REPAIR)
	assert_bool(table.now().is_silent).is_true()
	assert_int(table.now().changes_left).is_equal(3)
	_play(table)
	assert_bool(table.now().is_over).is_true()
	assert_bool(table.now().is_solved).is_false()
	assert_int(table.finish(data).size()).is_equal(0)
	assert_bool(RoomProfile.was_told(data, REPAIR)).is_false()
	assert_int(table.ask_what_is_wrong(data).size()).is_greater(0)
	assert_bool(RoomProfile.was_told(data, REPAIR)).is_true()


## Every bag arrives, but nobody took turns: the screen can say so.
func test_a_board_says_what_came_of_its_wish() -> void:
	var table: ModelTable = ModelTable.new("left_and_right")
	for x: int in range(1, 10):
		_belt(table, Vector2i(x, 4), "east")
	for y: int in range(4, 1, -1):
		_belt(table, Vector2i(10, y), "north")
	assert_dict(table.now().wish).is_empty()
	_play(table)
	var now: BoardNow = table.now()
	assert_int(now.delivered).is_equal(now.planned)
	assert_bool(now.is_solved).is_false()
	assert_str(str(now.wish["outcome"])).is_equal("broken")


func test_every_board_opens_as_an_airport() -> void:
	for drawer: int in RoomCatalog.drawers().size():
		for board: String in RoomCatalog.boards(drawer):
			var table: ModelTable = ModelTable.new(board, str(_answer(board)["code"]))
			var numbers: PackedInt32Array = RoomCatalog.numbers_of(_answer(board))
			assert_int(table.now().price).is_equal(numbers[0])
			assert_int(RoomCatalog.drawer_of(board)).is_equal(drawer)


## Whoever writes a better number under an honest plan is not on the board.
func test_a_false_entry_is_refused() -> void:
	var table: ModelTable = ModelTable.new(BOARD, str(_answer(BOARD)["code"]))
	_play(table)
	table.finish(SaveMigrations.defaults())
	for number: int in RoomCatalog.NUMBERS.size():
		var leaderboard: String = BoardJury.leaderboard(BOARD, number, table.airport.sim.edition())
		var honest: int = table.airport.sim.scores()[number]
		_backend.submit_score(leaderboard, honest - 1, table.airport.sim.plan())
		_backend.submit_score(leaderboard, honest + 1, PackedByteArray([1, 2, 3]))
		var asked: Array[Dictionary] = []
		_backend.board_arrived.connect(
			func(_name: String, rows: Array[Dictionary]) -> void: asked.assign(rows),
			CONNECT_ONE_SHOT
		)
		_backend.ask_for_board(leaderboard)
		# The least is the best one here.
		assert_int(asked[0]["score"]).is_equal(honest - 1)
		var jury: BoardJury = auto_free(BoardJury.create(BOARD, number))
		add_child(jury)
		var good: Array[Dictionary] = []
		jury.judged.connect(
			func(rows: Array[Dictionary], _refused: int, _is_over: bool) -> void: good.assign(rows)
		)
		jury.look_at(asked)
		while not jury._waiting.is_empty():
			await jury.judged
		assert_int(good.size()).is_equal(1)
		assert_int(good[0]["score"]).is_equal(honest)
		assert_int(good[0]["rank"]).is_equal(1)


func test_the_name_of_a_leaderboard_changes_with_the_edition() -> void:
	var one: String = BoardJury.leaderboard(BOARD, 0, 1)
	assert_str(one).is_equal("least_short_belts_price_00000001")
	assert_str(BoardJury.leaderboard(BOARD, 0, 2)).is_not_equal(one)
	assert_bool(PlatformBackend.is_least_first(one)).is_true()
	assert_bool(PlatformBackend.is_least_first("daily_1_0")).is_false()


func test_a_curve_has_the_best_on_the_left() -> void:
	var curve: BoardCurve = BoardCurve.of([10, 10, 12, 40], 12)
	assert_array([curve.starts[0], curve.counts[0]]).is_equal([10, 3])
	(
		assert_int(Array(curve.counts).reduce(func(sum: int, one: int) -> int: return sum + one))
		. is_equal(4)
	)
	assert_int(curve.starts.size()).is_less_equal(BoardCurve.MOST_COLUMNS)
	assert_int(curve.starts[curve.mine]).is_less_equal(12)
	assert_int(BoardCurve.of([], -1).starts.size()).is_equal(0)
	var bots: BoardCurve = BoardCurve.of_bots(BOARD, 0, -1)
	assert_bool(bots.is_by_bots).is_true()
	assert_int(bots.mine).is_equal(-1)


func test_whoever_has_the_best_number_is_unbeaten() -> void:
	var others: PackedInt32Array = [40, 60]
	assert_bool(BoardCurve.of(others, 40).is_unbeaten(40)).is_true()
	assert_bool(BoardCurve.of(others, 41).is_unbeaten(41)).is_false()
	assert_bool(BoardCurve.of([], 1).is_unbeaten(1)).is_false()
