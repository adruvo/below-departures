class_name PausePage
extends BoardPage
## The game stands still. Whoever opens it pauses the tree.

signal menu_requested
signal code_wanted
signal report_wanted
## Only of a board of the Model Room.
signal clear_wanted
signal stop_wanted
signal room_wanted
## The day that runs shall begin once more. The player has said twice that it shall.
signal day_again_wanted

const WIDTH: float = 520.0

## Whether the way to the Model Room is on it.
var has_room_way: bool = false
## Whether a board runs that can be stopped.
var can_stop: bool = false

var _is_board: bool = false
var _can_begin_again: bool = false


static func create(is_board: bool = false, can_begin_again: bool = false) -> PausePage:
	var page: PausePage = PausePage.new()
	page.name = "PausePage"
	page.width = WIDTH
	page._is_board = is_board
	page.shade = 0.55
	page._can_begin_again = can_begin_again
	page.process_mode = Node.PROCESS_MODE_ALWAYS
	return page


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		Audio.play(&"ui_back")
		finish()
	else:
		super(event)


func _build() -> void:
	_title("PAUSE_TITLE")
	first = _add("PAUSE_RESUME", &"GoButton", finish)
	if can_stop:
		_add("BOARD_STOP", &"PlainButton", _leave_with.bind(stop_wanted))
	if _can_begin_again:
		_add("PAUSE_DAY_AGAIN", &"PlainButton", _on_day_again)
	_add("MENU_SETTINGS", &"PlainButton", _on_settings)
	if _is_board:
		_add("BOARD_CLEAR", &"PlainButton", _leave_with.bind(clear_wanted))
	_add("BOARD_CODE" if _is_board else "PAUSE_SHARE", &"PlainButton", code_wanted.emit)
	_add("PROBLEM_REPORT", &"PlainButton", report_wanted.emit)
	if has_room_way:
		_add("ROOM_BACK" if _is_board else "ROOM_TITLE", &"PlainButton", room_wanted.emit)
	var last: Button = _add("PAUSE_TO_MENU", &"PlainButton", _on_menu)
	# Upwards from the first line is the short way to the last ones.
	first.focus_neighbor_top = first.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(first)
	var kept: String = "BOARD_STAYS" if _is_board else "PAUSE_TO_MENU_TEXT"
	Ui.paragraph(foot, kept, &"PaperNote", 200.0).size_flags_horizontal = (Control.SIZE_EXPAND_FILL)


func _add(text: String, look: StringName, action: Callable) -> Button:
	var button: Button = Ui.button(body, text, look, action)
	button.custom_minimum_size.y = Tokens.ROW + 8.0
	return button


func _leave_with(wish: Signal) -> void:
	finish()
	wish.emit()


func _on_settings() -> void:
	UiOverlay.open(self, SettingsPage.create(report_wanted.emit), get_parent())


func _on_day_again() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.warn(
		"PAUSE_DAY_AGAIN_TITLE", "PAUSE_DAY_AGAIN_TEXT", "PAUSE_DAY_AGAIN"
	)
	UiOverlay.open(self, dialog, get_parent())
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				day_again_wanted.emit()
	)


## Nothing is lost, so nobody asks.
func _on_menu() -> void:
	menu_requested.emit()
