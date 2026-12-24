extends GdUnitTestSuite

## The board of a schedule: a score stands there when its plan earns it.

const DATE: int = 20800

var _before: PlatformBackend
var _backend: NullBackend


func before_test() -> void:
	_before = Platform.backend
	_backend = NullBackend.new()
	Platform.backend = _backend


func after_test() -> void:
	Platform.backend = _before


func _played() -> Airport:
	var airport: Airport = Airport.open_daily(DATE)
	airport.order({"do": "open_day"})
	while airport.is_day():
		airport.run(200)
	return airport


func _texts(page: DailyPage) -> Array:
	var texts: Array = []
	for label: Label in page._rows.find_children("*", "Label", true, false):
		texts.append(label.text)
	return texts


func test_only_scores_that_somebody_earned_are_on_the_board() -> void:
	var airport: Airport = _played()
	var till: int = Fields.whole(airport.sim.books(), "money")
	var plan: PackedByteArray = airport.sim.plan()
	var board: String = Session.board_of(DATE, airport.sim)
	_backend.submit_score(board, till + 1000000, plan)
	_backend.submit_score(board, till + 500, PackedByteArray([1, 2, 3]))
	_backend.submit_score(board, till + 1, PackedByteArray())
	var page: DailyPage = auto_free(DailyDesk.open_page(DATE, till, plan))
	add_child(page)
	assert_array(_texts(page)).is_equal(["DAILY_CHECKING"])
	await _jury_of(page).judged
	await _until_over(page)
	assert_array(_texts(page)).is_equal(
		["1.", tr("DAILY_YOU"), Amounts.money(till), tr("DAILY_REFUSED").format({"count": 3})]
	)


func _jury_of(page: DailyPage) -> DailyJury:
	return page.find_children("*", "DailyJury", true, false)[0]


func _until_over(page: DailyPage) -> void:
	while not _jury_of(page)._waiting.is_empty():
		await _jury_of(page).judged


func test_a_page_ends_after_ten_lines_and_the_own_one() -> void:
	var airport: Airport = _played()
	var till: int = Fields.whole(airport.sim.books(), "money")
	var rows: Array[Dictionary] = []
	for index: int in 14:
		var row: Dictionary = {"rank": index + 1, "name": "x", "score": till, "is_me": index == 12}
		row["plan"] = airport.sim.plan()
		rows.append(row)
	rows[3]["score"] = till + 5
	var jury: DailyJury = auto_free(DailyJury.create(DATE))
	add_child(jury)
	var last: Array[Dictionary] = []
	jury.judged.connect(
		func(good: Array[Dictionary], _refused: int, _is_over: bool) -> void: last.assign(good)
	)
	jury.look_at(rows)
	while not jury._waiting.is_empty():
		await jury.judged
	assert_int(last.size()).is_equal(DailyJury.MOST_ROWS + 1)
	assert_int(last[3]["rank"]).is_equal(4)
	assert_int(last[-1]["rank"]).is_equal(12)
