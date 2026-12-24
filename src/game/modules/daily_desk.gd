class_name DailyDesk
extends Node
## Behind the page of the daily schedule: sends in what was earned, asks the platform for the
## board and lets the jury play every entry again before it is shown.

var _page: DailyPage
var _jury: DailyJury
var _date: int
## How the score came there, for everybody who wants to look.
var _plan: PackedByteArray


## `score` is -1 before the day was played.
static func open_page(
	date: int, score: int = -1, plan: PackedByteArray = PackedByteArray()
) -> DailyPage:
	var day: Dictionary = Time.get_datetime_dict_from_unix_time(date * Session.SECONDS_A_DAY)
	var has_machine: bool = not SaveProfile.daily_machine(Save.data, date).is_empty()
	var page: DailyPage = DailyPage.create(Airport.daily_id(date), day, score, has_machine)
	var desk: DailyDesk = DailyDesk.new()
	desk._page = page
	desk._date = date
	desk._plan = plan
	page.add_child(desk)
	return page


func _ready() -> void:
	_jury = DailyJury.create(_date)
	_jury.judged.connect(_page.show_rows)
	add_child(_jury)
	Platform.backend.board_arrived.connect(_on_board)
	var board: String = Session.board_of(_date, _jury.sim)
	if _page.score >= 0:
		Platform.backend.submit_score(board, _page.score, _plan)
	if not Platform.backend.ask_for_board(board):
		_page.say("DAILY_NO_BOARD")


func _on_board(board: String, rows: Array[Dictionary]) -> void:
	if board == Session.board_of(_date, _jury.sim):
		_jury.look_at(rows)
