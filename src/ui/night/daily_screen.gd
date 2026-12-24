class_name DailyScreen
extends NightScreen
## The schedule of the day: where it is played, and who is ahead. Opened from the main menu and
## after the evening of such a day.

## Open the hall, empty or with the machine of the last try.
signal play_pressed(with_machine: bool)

const WIDTH: float = 760.0
const PICTURE: Vector2 = Vector2(760.0, 214.0)

## What the till held in the evening, -1 before the day was played.
var _score: int = -1
## How it came there, for everybody who wants to look.
var _plan: PackedByteArray
var _date: int
var _rows: VBoxContainer
var _jury: DailyJury


static func create(
	date: int, score: int = -1, plan: PackedByteArray = PackedByteArray()
) -> DailyScreen:
	var screen: DailyScreen = DailyScreen.new()
	screen.name = "DailyScreen"
	screen._date = date
	screen._score = score
	screen._plan = plan
	return screen


func _build() -> void:
	var airport: String = Airport.daily_id(_date)
	var day: Dictionary = Time.get_datetime_dict_from_unix_time(_date * Session.SECONDS_A_DAY)
	_title("AIRPORT_" + airport.to_upper(), tr("DAILY_SMALL").format(day))
	if _score >= 0:
		var result: String = tr("DAILY_RESULT").format({"money": Amounts.money(_score)})
		Ui.paragraph(_page, result, &"BodyLabel", WIDTH).auto_translate_mode = (
			Node.AUTO_TRANSLATE_MODE_DISABLED
		)
	else:
		_page.add_child(_postcard(airport))
		Ui.paragraph(_page, "DAILY_TEXT", &"BodyLabel", WIDTH)
	Ui.label(_page, "DAILY_BOARD", &"SectionLabel")
	_rows = Ui.column(_page, 6)
	_rows.custom_minimum_size = Vector2(WIDTH, 0.0)
	Ui.label(_rows, "DAILY_WAITING", &"DimLabel")
	var foot: HBoxContainer = Ui.row(_page, 20)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "COMMON_BACK", &"SmallButton", finish)
	var text: String = "DAILY_AGAIN" if _score >= 0 else "DAILY_PLAY"
	var has_machine: bool = not SaveProfile.daily_machine(Save.data, _date).is_empty()
	var look: StringName = &"SmallButton" if has_machine else &"PrimaryButton"
	var play: Button = Ui.button(foot, text, look, play_pressed.emit.bind(false))
	if has_machine:
		play = Ui.button(foot, "DAILY_REBUILD", &"PrimaryButton", play_pressed.emit.bind(true))
	UiOverlay.focus(play)
	_jury = DailyJury.create(_date)
	_jury.judged.connect(_show_rows)
	add_child(_jury)
	Platform.backend.board_arrived.connect(_on_board)
	_ask()


func _ask() -> void:
	var board: String = Session.board_of(_date, _jury.sim)
	if _score >= 0:
		Platform.backend.submit_score(board, _score, _plan)
	if not Platform.backend.ask_for_board(board):
		_say("DAILY_NO_BOARD")


func _postcard(airport: String) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.texture = load("res://assets/textures/airports/%s.png" % airport)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.custom_minimum_size = PICTURE
	return picture


func _say(text: String) -> void:
	Ui.clear(_rows)
	Ui.label(_rows, text, &"DimLabel")


func _on_board(board: String, rows: Array[Dictionary]) -> void:
	if board == Session.board_of(_date, _jury.sim):
		_jury.look_at(rows)


func _show_rows(rows: Array[Dictionary], refused: int, is_over: bool) -> void:
	Ui.clear(_rows)
	if rows.is_empty() and is_over:
		Ui.label(_rows, "DAILY_EMPTY", &"DimLabel")
	for entry: Dictionary in rows:
		var row: HBoxContainer = Ui.row(_rows, 16)
		var is_me: bool = Fields.flag(entry, "is_me")
		var look: StringName = &"BodyLabel" if is_me else &"DimLabel"
		var rank: Label = Ui.label(row, "%d." % Fields.whole(entry, "rank"), &"MonoLabel", false)
		rank.custom_minimum_size.x = 72.0
		var who: String = entry["name"]
		if who.is_empty():
			var is_new: bool = Fields.whole(entry, "score") == _score
			who = tr("DAILY_YOU" if is_new or _score < 0 else "DAILY_YOU_BEFORE")
		var player: Label = Ui.label(row, who, look, false)
		player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		player.clip_text = true
		Ui.label(row, Amounts.money(Fields.whole(entry, "score")), &"MonoLabel", false)
	if not is_over:
		Ui.label(_rows, "DAILY_CHECKING", &"DimLabel")
	elif refused > 0:
		var left_out: String = tr("DAILY_REFUSED").format({"count": refused})
		Ui.label(_rows, left_out, &"DimLabel", false)
