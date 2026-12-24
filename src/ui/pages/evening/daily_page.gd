class_name DailyPage
extends BoardPage
## The schedule of the day: where it is played, and who is ahead. Opened from the main menu and
## after the evening of such a day. It is told what the board says, see DailyDesk.

## Open the hall, empty or with the machine of the last try.
signal play_pressed(with_machine: bool)

const WIDTH: float = 880.0
const PICTURE_HEIGHT: float = 200.0
const RANK_WIDTH: float = 72.0

## What the till held in the evening, -1 before the day was played.
var score: int = -1

var _airport_id: String
var _day: Dictionary
var _has_machine: bool
var _rows: VBoxContainer


## `day` as Time gives it, `has_machine` when there is one from an earlier try.
static func create(
	airport_id: String, day: Dictionary, new_score: int, has_machine: bool
) -> DailyPage:
	var page: DailyPage = DailyPage.new()
	page.name = "DailyPage"
	page.width = WIDTH
	page.score = new_score
	page._airport_id = airport_id
	page._day = day
	page._has_machine = has_machine
	page._rows = VBoxContainer.new()
	page.say("DAILY_WAITING")
	return page


func _build() -> void:
	_title("AIRPORT_" + _airport_id.to_upper(), tr("DAILY_SMALL").format(_day))
	if score >= 0:
		var result: String = tr("DAILY_RESULT").format({"money": Amounts.money(score)})
		Ui.paragraph(body, result, &"PaperLead", 200.0).auto_translate_mode = (
			Node.AUTO_TRANSLATE_MODE_DISABLED
		)
	else:
		var texture: Texture2D = load("res://assets/textures/airports/%s.png" % _airport_id)
		var picture: TextureRect = Ui.picture(body, texture, PICTURE_HEIGHT)
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		Ui.paragraph(body, "DAILY_TEXT", &"PaperBody", 200.0)
	Ui.label(body, "DAILY_BOARD", &"PaperLead")
	_rows.add_theme_constant_override("separation", 0)
	body.add_child(_rows)
	Ui.button(foot, "COMMON_BACK", &"PlainButton", finish)
	_push()
	var text: String = "DAILY_AGAIN" if score >= 0 else "DAILY_PLAY"
	if _has_machine:
		Ui.button(foot, text, &"PlainButton", play_pressed.emit.bind(false))
		_way_on("DAILY_REBUILD", play_pressed.emit.bind(true))
	else:
		_way_on(text, play_pressed.emit.bind(false))


func say(text: String) -> void:
	Ui.clear(_rows)
	Ui.paragraph(_rows, text, &"PaperNote", 200.0)


## The board as far as it is known. `refused` were left out because no day ends like that.
func show_rows(entries: Array[Dictionary], refused: int, is_over: bool) -> void:
	Ui.clear(_rows)
	if entries.is_empty() and is_over:
		say("DAILY_EMPTY")
	for entry: Dictionary in entries:
		_add_row(entry)
	if not is_over:
		Ui.paragraph(_rows, "DAILY_CHECKING", &"PaperNote", 200.0)
	elif refused > 0:
		var left_out: String = tr("DAILY_REFUSED").format({"count": refused})
		Ui.label(_rows, left_out, &"PaperNote", false)


func _add_row(entry: Dictionary) -> void:
	var line: PanelContainer = Ui.panel(_rows, &"PaperRow")
	var row: HBoxContainer = Ui.row(line, 16)
	row.custom_minimum_size.y = Tokens.TARGET
	var is_me: bool = Fields.flag(entry, "is_me")
	if is_me:
		line.draw.connect(
			func() -> void: line.draw_rect(Rect2(Vector2.ZERO, line.size), Tokens.CHOSEN_ROW)
		)
	var rank: Label = Ui.label(row, "%d." % Fields.whole(entry, "rank"), &"PaperNumber", false)
	rank.custom_minimum_size.x = RANK_WIDTH
	var who: String = entry["name"]
	if who.is_empty():
		var is_new: bool = Fields.whole(entry, "score") == score
		who = tr("DAILY_YOU" if is_new or score < 0 else "DAILY_YOU_BEFORE")
	var player: Label = Ui.label(row, who, &"PaperStrong" if is_me else &"PaperBody", false)
	player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player.clip_text = true
	Ui.label(row, Amounts.money(Fields.whole(entry, "score")), &"PaperNumber", false)
