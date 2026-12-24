class_name AirportsPage
extends Page
## All airports of the career as boarding cards. Finished ones stay playable. One is chosen, and
## the yellow button, or a second press, flies there.

signal airport_chosen(id: String)

const MARGIN: Vector2 = Vector2(96.0, 42.0)
const LEAST_MARGIN: Vector2 = Vector2(24.0, 14.0)
const COLUMNS: int = 2
const TIGHT: float = 1600.0

var _frame: VBoxContainer
var _cards: Dictionary[String, BoardingPass] = {}
var _chosen: String = ""
var _fly: Button


static func create() -> AirportsPage:
	var page: AirportsPage = AirportsPage.new()
	page.name = "AirportsPage"
	page.shade = 0.55
	return page


func card_of(id: String) -> BoardingPass:
	return _cards.get(id)


func fly_button() -> Button:
	return _fly


func _build() -> void:
	_frame = Ui.column(self, 18)
	Ui.label(_frame, "SELECT_TITLE", &"CaseHuge")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	_frame.add_child(scroll)
	var grid: GridContainer = GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 18)
	scroll.add_child(grid)
	for id: String in GameConfig.AIRPORTS:
		var card: BoardingPass = BoardingPass.create(id, size.x < TIGHT)
		card.pressed.connect(_on_pressed.bind(id))
		card.focus_entered.connect(_choose.bind(id))
		grid.add_child(card)
		_cards[id] = card
	var foot: HBoxContainer = Ui.row(_frame, Tokens.GAP)
	Ui.button(foot, "COMMON_BACK", &"PlainButton", finish)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	_fly = Ui.button(foot, "SELECT_FLY", &"GoButton", _leave_for)
	var id: String = SaveProfile.current(Save.data)
	if not _cards.has(id) or _cards[id].disabled:
		id = GameConfig.AIRPORTS[0]
	_choose(id)
	first = _cards[id]


func _choose(id: String) -> void:
	_chosen = id
	for other: String in _cards:
		_cards[other].set_pressed_no_signal(other == id)


## The pass that has the focus is the chosen one already: a press on it flies.
func _on_pressed(id: String) -> void:
	var is_again: bool = _chosen == id and first == _cards[id]
	_choose(id)
	first = _cards[id]
	if is_again:
		_leave_for()


func _leave_for() -> void:
	Audio.play(&"ui_confirm")
	airport_chosen.emit(_chosen)


func _fit() -> void:
	if _frame == null:
		return
	var margin: Vector2 = (size * Vector2(0.05, 0.039)).clamp(LEAST_MARGIN, MARGIN)
	_frame.position = margin
	_frame.size = size - margin * 2.0
