class_name RoomScreen
extends Control
## What is written over the table of the Model Room: the drawers above, a name under every board,
## and a slip about the one that is looked at.

signal drawer_chosen(place: int)
signal board_pointed(index: int)
signal board_chosen(board: String, solution: String)
signal left

const EDGE: float = 28.0
const HEAD: float = 40.0
const SLIP: float = 420.0
const NUMBER_ROW: float = 46.0

var _book: RoomBook
var _drawers: Array[RoomDrawer] = []
var _open: int = 0
var _boards: Array[BoardButton] = []
var _tabs: Array[BoardButton] = []
var _over_table: Control = Control.new()
var _slip: VBoxContainer
var _shown: BoardCard


static func create(book: RoomBook) -> RoomScreen:
	var screen: RoomScreen = RoomScreen.new()
	screen.name = "RoomScreen"
	screen._book = book
	screen._drawers = book.drawers()
	return screen


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over_table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over_table)
	_build_head()
	_build_drawers()
	var paper: PanelContainer = Ui.panel(self, &"PaperPanel")
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	paper.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	paper.grow_vertical = Control.GROW_DIRECTION_BOTH
	paper.custom_minimum_size.x = SLIP
	paper.offset_right = -EDGE
	_slip = Ui.column(paper, 10)


## Where the table can be seen: beside the slip and under the head.
func free_area() -> Rect2:
	return Rect2(EDGE, HEAD, size.x - SLIP - EDGE * 3.0, size.y - HEAD - EDGE - BoardButton.LABEL)


## Where the boards and the drawers are in the picture, in their order.
func lay_out(boards: Array[Rect2], drawers: Array[Rect2]) -> void:
	for index: int in mini(boards.size(), _boards.size()):
		_boards[index].lie_at(boards[index])
	for index: int in drawers.size():
		_tabs[index].lie_at(drawers[index])


## `wanted` is the board to look at first, if it lies here.
func show_drawer(place: int, wanted: String = "") -> void:
	_open = place
	Ui.clear(_over_table)
	_boards.clear()
	var cards: Array[BoardCard] = _drawers[place].boards
	var first: int = 0
	for index: int in cards.size():
		var button: BoardButton = BoardButton.of_board(cards[index])
		button.focus_entered.connect(_look_at.bind(index))
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(_play.bind(""))
		_over_table.add_child(button)
		_boards.append(button)
		if cards[index].id == wanted:
			first = index
	UiOverlay.focus(_boards[first])


func button_of(index: int) -> BoardButton:
	return _boards[index]


func _unhandled_input(event: InputEvent) -> void:
	var way: int = SettingsPage.way_of(event)
	if way != 0:
		get_viewport().set_input_as_handled()
		_turn(way)
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play(&"ui_back")
		left.emit()


## To the next drawer that is open.
func _turn(way: int) -> void:
	for step: int in range(1, _drawers.size()):
		var place: int = posmod(_open + way * step, _drawers.size())
		if _drawers[place].is_open:
			_choose(place)
			return


func _choose(place: int) -> void:
	if not _drawers[place].is_open:
		Audio.play(&"ui_error")
		return
	Audio.play(&"ui_click")
	drawer_chosen.emit(place)


func _build_head() -> void:
	var paper: PanelContainer = Ui.panel(self, &"PaperPanel")
	paper.position = Vector2(EDGE, EDGE)
	var row: HBoxContainer = Ui.row(paper, 14)
	Ui.label(row, "ROOM_TITLE", &"PaperHeading").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var back: Button = Ui.button(row, "COMMON_BACK", &"PlainButton", left.emit)
	back.focus_mode = Control.FOCUS_NONE


func _build_drawers() -> void:
	for place: int in _drawers.size():
		var drawer: RoomDrawer = _drawers[place]
		var words: Dictionary = {
			"number": place + 1, "solved": drawer.solved, "count": drawer.boards.size()
		}
		var key: String = "ROOM_DRAWER" if drawer.is_open else "ROOM_DRAWER_SHUT"
		var tab: BoardButton = BoardButton.of_drawer(tr(key).format(words))
		tab.pressed.connect(_choose.bind(place))
		add_child(tab)
		tab.focus_entered.connect(_look_at_drawer.bind(place))
		tab.mouse_entered.connect(tab.grab_focus)
		_tabs.append(tab)


## What still has to happen before a drawer opens, "" for one that is open.
static func why_shut(drawer: RoomDrawer) -> String:
	if drawer.is_open:
		return ""
	if not drawer.airport.is_empty():
		var words: String = TranslationServer.translate("ROOM_NEEDS_AIRPORT")
		return words.format({"airport": drawer.airport})
	return Counted.text("ROOM_NEEDS_BOARDS", drawer.missing).format({"count": drawer.missing})


func _look_at(index: int) -> void:
	board_pointed.emit(index)
	_shown = _drawers[_open].boards[index]
	Ui.clear(_slip)
	var number: String = tr("BOARD_NUMBER").format({"number": _shown.number})
	Ui.label(_slip, number, &"PaperNote", false)
	Ui.label(_slip, _shown.title, &"PaperHeading", false)
	Ui.paragraph(_slip, _shown.request, &"PaperBody", SLIP - 60.0)
	if _shown.was_told:
		Ui.paragraph(_slip, "ROOM_TOLD", &"PaperNote", SLIP - 60.0)
	if _shown.is_solved:
		_add_solutions()
	var play: Button = Ui.button(_slip, "ROOM_PLAY", &"GoButton", _play.bind(""))
	play.focus_mode = Control.FOCUS_NONE


## A drawer that is shut says what opens it.
func _look_at_drawer(place: int) -> void:
	board_pointed.emit(-1)
	var drawer: RoomDrawer = _drawers[place]
	Ui.clear(_slip)
	Ui.label(_slip, _tabs[place].accessibility_name, &"PaperHeading", false)
	if drawer.is_open:
		for card: BoardCard in drawer.boards:
			var line: HBoxContainer = Ui.row(_slip, 8)
			var check: TextureRect = Ui.picture(line, Ui.icon("check"), 22.0)
			check.modulate = Tokens.good() if card.is_solved else Color.TRANSPARENT
			Ui.label(line, "%d  %s" % [card.number, card.title], &"PaperBody", false)
	else:
		var why: Label = Ui.paragraph(_slip, "", &"PaperBody", SLIP - 60.0)
		why.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		why.text = why_shut(drawer)


## The best machine in each number. A press puts it on the table.
func _add_solutions() -> void:
	Ui.label(_slip, "ROOM_KEPT", &"PaperStrong")
	for number: int in _shown.best.size():
		var row: Button = Ui.button(_slip, "", &"PlainButton", _play_best.bind(number))
		row.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		row.custom_minimum_size.y = NUMBER_ROW
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var value: String = BoardSlip.number_text(number, _shown.best[number])
		row.text = "%s: %s" % [tr(BoardSlip.NUMBERS[number]), value]


func _play_best(number: int) -> void:
	_play(_book.solution(_shown.id, number))


func _play(solution: String) -> void:
	Audio.play(&"ui_click")
	board_chosen.emit(_shown.id, solution)
